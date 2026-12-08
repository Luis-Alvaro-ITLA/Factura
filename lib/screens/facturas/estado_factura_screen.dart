import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

/// Muestra el resultado de la factura y consulta el estado en DGII
/// cada 3 segundos hasta que sea final (es_final: true).
class EstadoFacturaScreen extends StatefulWidget {
  final Map<String, dynamic> factura;
  const EstadoFacturaScreen({super.key, required this.factura});

  @override
  State<EstadoFacturaScreen> createState() => _EstadoFacturaScreenState();
}

class _EstadoFacturaScreenState extends State<EstadoFacturaScreen> {
  static const _maxIntentos = 60; // 60 x 3 s = 3 minutos maximo

  Timer? _timer;
  bool _consultando = false;
  bool _final = false;
  bool _agotado = false;
  int _intentos = 0;
  String? _error;

  late String _estado = widget.factura['estado_dgii']?.toString() ?? 'enviado';
  late String? _mensajeDgii = widget.factura['mensaje_dgii']?.toString();

  String get _id => widget.factura['id'].toString();

  @override
  void initState() {
    super.initState();
    if (_estado == 'enviado') {
      _iniciarPolling();
    } else {
      _final = true; // ya llego aceptada o rechazada
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _iniciarPolling() {
    _timer?.cancel();
    _intentos = 0;
    _agotado = false;
    _error = null;
    _consultar();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _consultar());
  }

  Future<void> _consultar() async {
    if (_consultando) return;
    if (_intentos >= _maxIntentos) {
      _timer?.cancel();
      setState(() => _agotado = true);
      return;
    }
    _intentos++;
    _consultando = true;
    try {
      final r = await ApiService.get('/facturas/$_id/estado');
      if (!mounted) return;
      setState(() {
        _estado = r['estado_dgii']?.toString() ?? _estado;
        _mensajeDgii = r['mensaje_dgii']?.toString();
        _error = null;
        if (r['es_final'] == true) {
          _final = true;
          _timer?.cancel();
        }
      });
    } catch (e) {
      // Ante cualquier error (incluido 429) se detiene: nada de bucles.
      _timer?.cancel();
      if (mounted) setState(() => _error = e.toString());
    } finally {
      _consultando = false;
    }
  }

  Color get _color {
    switch (_estado) {
      case 'aceptado':
        return Colors.green;
      case 'aceptado_obs':
        return Colors.orange;
      case 'rechazado':
        return Colors.red;
      default:
        return Colors.blueGrey;
    }
  }

  String get _titulo {
    switch (_estado) {
      case 'aceptado':
        return 'Aceptada por DGII';
      case 'aceptado_obs':
        return 'Aceptada con observaciones';
      case 'rechazado':
        return 'Rechazada por DGII';
      default:
        return 'Esperando respuesta de DGII...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.factura;
    return Scaffold(
      appBar: AppBar(title: const Text('Estado de la factura')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 16),
            if (!_final && _error == null && !_agotado)
              const CircularProgressIndicator()
            else
              Icon(
                _estado == 'rechazado' ? Icons.cancel : Icons.check_circle,
                size: 64,
                color: _color,
              ),
            const SizedBox(height: 16),
            Text(_titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: _color)),
            const SizedBox(height: 24),
            _dato('NCF', f['ncf']?.toString() ?? '-'),
            _dato('Tipo', f['tipo_nombre']?.toString() ?? f['tipo_ecf'].toString()),
            _dato('Total', dinero(f['total'] as num?)),
            if (_mensajeDgii != null && _mensajeDgii!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_mensajeDgii!, textAlign: TextAlign.center),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
              TextButton(
                  onPressed: _iniciarPolling, child: const Text('Reintentar')),
            ],
            if (_agotado) ...[
              const SizedBox(height: 12),
              const Text(
                  'DGII aun no responde. Puedes consultar de nuevo o revisarla luego en Mis facturas.',
                  textAlign: TextAlign.center),
              TextButton(
                  onPressed: _iniciarPolling, child: const Text('Consultar de nuevo')),
            ],
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_final ? 'Listo' : 'Volver'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(String t, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(t), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))],
        ),
      );
}
