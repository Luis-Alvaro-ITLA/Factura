import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../services/imagen_service.dart';
import '../../utils.dart';

/// Seccion de adjuntos (recibo, firma, foto) dentro del detalle de factura.
class AdjuntosFactura extends StatefulWidget {
  final String facturaId;
  const AdjuntosFactura({super.key, required this.facturaId});

  @override
  State<AdjuntosFactura> createState() => _AdjuntosFacturaState();
}

class _AdjuntosFacturaState extends State<AdjuntosFactura> {
  static const _maxAdjuntos = 5;
  List<Map<String, dynamic>> _adjuntos = [];
  bool _cargando = true;
  bool _subiendo = false;

  String get _ruta => '/facturas/${widget.facturaId}/adjuntos';

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await ApiService.get(_ruta);
      if (!mounted) return;
      setState(() {
        _adjuntos = (r['adjuntos'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _agregar() async {
    if (_adjuntos.length >= _maxAdjuntos) {
      mensaje(context, 'Maximo $_maxAdjuntos adjuntos por factura.', error: true);
      return;
    }
    var categoria = 'recibo';
    final descripcion = TextEditingController();

    final fuente = await showDialog<ImageSource>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Agregar adjunto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoria,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: const [
                  DropdownMenuItem(value: 'recibo', child: Text('Recibo')),
                  DropdownMenuItem(value: 'firma', child: Text('Firma del cliente')),
                  DropdownMenuItem(value: 'foto', child: Text('Foto')),
                  DropdownMenuItem(value: 'otro', child: Text('Otro')),
                ],
                onChanged: (v) => setLocal(() => categoria = v ?? 'recibo'),
              ),
              TextField(
                controller: descripcion,
                decoration:
                    const InputDecoration(labelText: 'Descripcion (opcional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            TextButton(
                onPressed: () => Navigator.pop(context, ImageSource.gallery),
                child: const Text('Galeria')),
            FilledButton(
                onPressed: () => Navigator.pop(context, ImageSource.camera),
                child: const Text('Camara')),
          ],
        ),
      ),
    );
    if (fuente == null) return;

    try {
      final archivo = await elegirImagen(fuente);
      if (archivo == null) return;
      setState(() => _subiendo = true);
      await ApiService.subirArchivo(_ruta, archivo, campo: 'archivo', campos: {
        'categoria': categoria,
        if (descripcion.text.trim().isNotEmpty)
          'descripcion': descripcion.text.trim(),
      });
      await _cargar();
      if (mounted) mensaje(context, 'Adjunto guardado.');
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  void _ver(Map<String, dynamic> a) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(a['categoria']?.toString() ?? 'Adjunto'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InteractiveViewer(
                  child: Image.network(ApiService.absoluta(a['url'].toString()))),
              if ((a['descripcion'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(a['descripcion'].toString()),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _eliminar(a);
            },
            child: const Text('Eliminar'),
          ),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Future<void> _eliminar(Map<String, dynamic> a) async {
    try {
      await ApiService.delete('$_ruta/${a['id']}');
      await _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
                child: Text('Adjuntos',
                    style: TextStyle(fontWeight: FontWeight.bold))),
            if (_subiendo)
              const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              TextButton.icon(
                onPressed: _agregar,
                icon: const Icon(Icons.attach_file),
                label: const Text('Agregar'),
              ),
          ],
        ),
        if (_cargando)
          const Center(child: CircularProgressIndicator())
        else if (_adjuntos.isEmpty)
          const Text('Sin adjuntos.')
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in _adjuntos)
                GestureDetector(
                  onTap: () => _ver(a),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          ApiService.absoluta(a['url'].toString()),
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                              width: 80,
                              height: 80,
                              child: Icon(Icons.broken_image)),
                        ),
                      ),
                      Text(a['categoria']?.toString() ?? '',
                          style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
