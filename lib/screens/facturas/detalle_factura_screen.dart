import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/api_service.dart';
import '../../services/gps_service.dart';
import '../../utils.dart';
import 'adjuntos_factura.dart';
import 'estado_factura_screen.dart';
import 'pdf_viewer_screen.dart';
import 'mis_facturas_screen.dart' show colorEstado;

class DetalleFacturaScreen extends StatefulWidget {
  final String id;
  const DetalleFacturaScreen({super.key, required this.id});

  @override
  State<DetalleFacturaScreen> createState() => _DetalleFacturaScreenState();
}

class _DetalleFacturaScreenState extends State<DetalleFacturaScreen> {
  Map<String, dynamic>? _f;
  String? _error;
  bool _cargando = true;
  bool _ocupado = false; // descargando PDF o creando enlace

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
      final r = await ApiService.get('/facturas/${widget.id}');
      if (!mounted) return;
      setState(() => _f = Map<String, dynamic>.from(r['factura'] as Map));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _verPdf() {
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PdfViewerScreen(
            facturaId: widget.id,
            titulo: (_f?['ncf'] ?? 'Factura').toString())));
  }

  Future<void> _compartir() async {
    setState(() => _ocupado = true);
    try {
      final r = await ApiService.post('/facturas/${widget.id}/compartir',
          body: {'horas': 24});
      final url = r['url']?.toString();
      if (url == null) throw ApiException('No se pudo crear el enlace.');
      await SharePlus.instance.share(ShareParams(
        text: 'Factura ${_f?['ncf'] ?? ''} (enlace valido por 24 horas): $url',
        subject: 'Factura ${_f?['ncf'] ?? ''}',
      ));
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _anular() async {
    final motivo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Anular factura'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Se emitira una nota de credito por el total de la factura. '
                'Esta accion no se puede deshacer.'),
            TextField(
              controller: motivo,
              decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Anular')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _ocupado = true);
    try {
      final pos = await obtenerPosicion();
      final r = await ApiService.post('/facturas/${widget.id}/nota-credito', body: {
        'codigo_modificacion': 1, // anulacion total
        'motivo': motivo.text.trim().isEmpty
            ? 'Anulacion de factura'
            : motivo.text.trim(),
        'latitud': pos.latitude,
        'longitud': pos.longitude,
        'uid': 'nc${DateTime.now().millisecondsSinceEpoch}',
      });
      final nota = Map<String, dynamic>.from(r['nota'] as Map);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => EstadoFacturaScreen(factura: nota)));
      if (mounted) _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de factura')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      TextButton(
                          onPressed: _cargar, child: const Text('Reintentar')),
                    ],
                  ),
                )
              : _contenido(),
    );
  }

  Widget _contenido() {
    final f = _f!;
    final receptor = (f['receptor'] as Map?) ?? {};
    final ubic = (f['ubicacion'] as Map?) ?? {};
    final items = (f['items'] as List?) ?? [];
    final estado = f['estado_dgii']?.toString();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Chip(
            label: Text(estado ?? '-',
                style: const TextStyle(color: Colors.white)),
            backgroundColor: colorEstado(estado),
          ),
        ),
        _dato('NCF', f['ncf']),
        _dato('Tipo', f['tipo_nombre'] ?? f['tipo_ecf']),
        _dato('Fecha', f['fecha_emision']),
        if (f['anulada'] == true) _dato('Anulada', 'Si'),
        if (f['mensaje_dgii'] != null && f['mensaje_dgii'].toString().isNotEmpty)
          _dato('Mensaje DGII', f['mensaje_dgii']),
        const Divider(height: 32),
        const Text('Cliente', style: TextStyle(fontWeight: FontWeight.bold)),
        _dato('Razon social', receptor['razon_social'] ?? 'Consumo final'),
        if (receptor['rnc'] != null) _dato('RNC', receptor['rnc']),
        const Divider(height: 32),
        const Text('Items', style: TextStyle(fontWeight: FontWeight.bold)),
        for (final it in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(it['descripcion']?.toString() ?? ''),
            subtitle: Text(
                '${it['cantidad']} x ${dinero(it['precio_unitario'] as num?)} · ITBIS ${it['tasa_itbis']}%'),
            trailing: Text(dinero(it['subtotal'] as num?)),
          ),
        const Divider(height: 32),
        _dato('Subtotal', dinero(f['subtotal'] as num?)),
        _dato('ITBIS', dinero(f['total_itbis'] as num?)),
        _dato('TOTAL', dinero(f['total'] as num?)),
        if (ubic['latitud'] != null) ...[
          const Divider(height: 32),
          _dato('Ubicacion', '${ubic['latitud']}, ${ubic['longitud']}'),
        ],
        const SizedBox(height: 24),
        if (estado == 'enviado')
          OutlinedButton.icon(
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => EstadoFacturaScreen(factura: f)));
              if (mounted) _cargar();
            },
            icon: const Icon(Icons.sync),
            label: const Text('Consultar estado en DGII'),
          ),
        if (_ocupado)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _verPdf,
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('Ver PDF'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _compartir,
                  icon: const Icon(Icons.share),
                  label: const Text('Compartir'),
                ),
              ),
            ],
          ),
        const Divider(height: 32),
        AdjuntosFactura(facturaId: widget.id),
        if ((estado == 'aceptado' || estado == 'aceptado_obs') &&
            f['anulada'] != true &&
            !_ocupado) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _anular,
            icon: const Icon(Icons.undo),
            label: const Text('Anular (nota de credito)'),
          ),
        ],
      ],
    );
  }

  Widget _dato(String t, Object? v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t),
            const SizedBox(width: 16),
            Flexible(
              child: Text(v?.toString() ?? '-',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
}
