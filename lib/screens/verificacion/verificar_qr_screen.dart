import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../services/api_service.dart';

/// Escanea el QR del PDF de una factura (o escribe el NCF) y la verifica.
class VerificarQrScreen extends StatefulWidget {
  const VerificarQrScreen({super.key});

  @override
  State<VerificarQrScreen> createState() => _VerificarQrScreenState();
}

class _VerificarQrScreenState extends State<VerificarQrScreen> {
  final _ncf = TextEditingController();
  bool _procesando = false;
  Map<String, dynamic>? _resultado;
  String? _error;

  @override
  void dispose() {
    _ncf.dispose();
    super.dispose();
  }

  void _alDetectar(BarcodeCapture captura) {
    // Evita llamar al API repetidamente mientras el QR sigue en pantalla (HAY QUE TENER CUIDADO CON NO QUEMAS LOS USOS)
    if (_procesando || _resultado != null || _error != null) return;
    final texto = captura.barcodes.firstOrNull?.rawValue;
    if (texto == null || texto.isEmpty) return;
    _verificar(qr: texto);
  }

  Future<void> _verificar({String? qr, String? ncf}) async {
    setState(() => _procesando = true);
    try {
      final r = await ApiService.get('/facturas/verificar', query: {
        if (qr != null) 'qr': qr,
        if (ncf != null) 'ncf': ncf,
      });
      if (mounted) setState(() => _resultado = r);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  void _reiniciar() => setState(() {
        _resultado = null;
        _error = null;
        _ncf.clear();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificar factura')),
      body: _procesando
          ? const Center(child: CircularProgressIndicator())
          : _resultado != null
              ? _vistaResultado()
              : _error != null
                  ? _vistaError()
                  : _vistaEscaner(),
    );
  }

  Widget _vistaEscaner() => Column(
        children: [
          Expanded(child: MobileScanner(onDetect: _alDetectar)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Text('Apunta al QR del PDF o escribe el NCF:'),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ncf,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(hintText: 'E310000000001'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final t = _ncf.text.trim();
                        if (t.isNotEmpty) _verificar(ncf: t);
                      },
                      child: const Text('Verificar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );

  Widget _vistaError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: _reiniciar, child: const Text('Escanear otra')),
            ],
          ),
        ),
      );

  Widget _vistaResultado() {
    final r = _resultado!;
    final valida = r['valida'] == true;
    final coinc = (r['coincidencias'] as Map?) ?? {};
    Widget fila(String t, dynamic ok) => ListTile(
          dense: true,
          leading: Icon(ok == true ? Icons.check_circle : Icons.cancel,
              color: ok == true ? Colors.green : Colors.red),
          title: Text(t),
        );
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(valida ? Icons.verified : Icons.cancel,
            size: 72, color: valida ? Colors.green : Colors.red),
        const SizedBox(height: 12),
        Text(valida ? 'Factura valida' : 'Factura NO valida',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(r['mensaje']?.toString() ?? '', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Text('NCF: ${r['ncf'] ?? '-'}', textAlign: TextAlign.center),
        Text(r['es_mia'] == true ? 'Es una de tus facturas' : 'No es tuya',
            textAlign: TextAlign.center),
        const Divider(height: 32),
        fila('RNC del emisor', coinc['rnc_emisor']),
        fila('Monto total', coinc['monto_total']),
        fila('Codigo de seguridad', coinc['codigo_seguridad']),
        fila('Fecha de emision', coinc['fecha_emision']),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: _reiniciar, child: const Text('Verificar otra')),
      ],
    );
  }
}
