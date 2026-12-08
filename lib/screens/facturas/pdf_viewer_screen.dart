import 'dart:io';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

/// Muestra el PDF de una factura dentro de la app. Se guarda una copia en el telefono para verla sin internet.
class PdfViewerScreen extends StatefulWidget {
  final String facturaId;
  final String titulo;
  const PdfViewerScreen(
      {super.key, required this.facturaId, required this.titulo});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? _ruta;
  String? _error;
  bool _cargando = true;
  bool _copiaLocal = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final carpeta = Directory('${dir.path}/pdfs');
      if (!await carpeta.exists()) await carpeta.create(recursive: true);
      final archivo = File('${carpeta.path}/factura_${widget.facturaId}.pdf');

      try {
        final bytes = await ApiService.descargar('/facturas/${widget.facturaId}/pdf');
        await archivo.writeAsBytes(bytes);
        _copiaLocal = false;
      } on ApiException catch (e) {
        if (e.sinConexion && await archivo.exists()) {
          _copiaLocal = true; // sin internet: usar la copia guardada
        } else {
          rethrow;
        }
      }
      if (mounted) setState(() => _ruta = archivo.path);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _compartir() async {
    if (_ruta == null) return;
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(_ruta!)],
        text: 'Factura ${widget.titulo}',
      ));
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    }
  }

  Future<void> _abrirExterno() async {
    if (_ruta == null) return;
    final res = await OpenFilex.open(_ruta!);
    if (res.type != ResultType.done && mounted) {
      mensaje(context, 'No hay otra app para abrir el PDF.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [
          if (_ruta != null) ...[
            IconButton(
                icon: const Icon(Icons.share),
                tooltip: 'Compartir PDF',
                onPressed: _compartir),
            IconButton(
                icon: const Icon(Icons.open_in_new),
                tooltip: 'Abrir con otra app',
                onPressed: _abrirExterno),
          ],
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                            onPressed: _cargar, child: const Text('Reintentar')),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    if (_copiaLocal)
                      Container(
                        width: double.infinity,
                        color: Colors.orange[800],
                        padding: const EdgeInsets.all(6),
                        child: const Text(
                          'Sin conexion: mostrando la copia guardada',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    Expanded(child: PdfViewer.file(_ruta!)),
                  ],
                ),
    );
  }
}
