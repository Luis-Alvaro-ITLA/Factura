import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import 'detalle_factura_screen.dart';
import 'mis_facturas_screen.dart' show colorEstado;

/// Mapa con un marcador por factura.
class MapaFacturasScreen extends StatefulWidget {
  const MapaFacturasScreen({super.key});

  @override
  State<MapaFacturasScreen> createState() => _MapaFacturasScreenState();
}

class _MapaFacturasScreenState extends State<MapaFacturasScreen> {
  final _facturas = <Map<String, dynamic>>[];
  bool _cargando = true;
  String? _error;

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
      // Las 100 facturas mas recientes (maximo por pagina del API)
      final r = await ApiService.get('/facturas',
          query: {'pagina': '1', 'por_pagina': '100'});
      final lista = (r['facturas'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((f) {
        final u = f['ubicacion'] as Map?;
        return u != null && u['latitud'] != null && u['longitud'] != null;
      }).toList();
      if (!mounted) return;
      setState(() {
        _facturas
          ..clear()
          ..addAll(lista);
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  LatLng _punto(Map<String, dynamic> f) {
    final u = f['ubicacion'] as Map;
    return LatLng((u['latitud'] as num).toDouble(), (u['longitud'] as num).toDouble());
  }

  void _mostrarFactura(Map<String, dynamic> f) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${f['ncf'] ?? '-'}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${f['tipo_nombre'] ?? ''} · ${f['fecha_emision'] ?? ''}'),
            Text('Total: ${dinero(f['total'] as num?)}'),
            Text('Estado: ${f['estado_dgii'] ?? '-'}'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        DetalleFacturaScreen(id: f['id'].toString())));
              },
              child: const Text('Ver detalle'),
            ),
          ],
        ),
      ),
    );
  }

  MapOptions _opciones(List<LatLng> puntos) {
    // Si hay un solo punto (o todos iguales) se centra con zoom fijo;
    // si hay varios distintos, se ajusta la camara para verlos todos.
    final lats = puntos.map((p) => p.latitude);
    final lngs = puntos.map((p) => p.longitude);
    final dispersion =
        (lats.reduce((a, b) => a > b ? a : b) - lats.reduce((a, b) => a < b ? a : b)) +
            (lngs.reduce((a, b) => a > b ? a : b) - lngs.reduce((a, b) => a < b ? a : b));
    if (puntos.length == 1 || dispersion < 0.0001) {
      return MapOptions(initialCenter: puntos.first, initialZoom: 15);
    }
    return MapOptions(
      initialCameraFit: CameraFit.coordinates(
        coordinates: puntos,
        padding: const EdgeInsets.all(48),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de facturas')),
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
              : _facturas.isEmpty
                  ? const Center(child: Text('No hay facturas con ubicacion.'))
                  : _mapa(),
    );
  }

  Widget _mapa() {
    final puntos = _facturas.map(_punto).toList();
    return FlutterMap(
      options: _opciones(puntos),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.facturacion',
        ),
        MarkerLayer(
          markers: [
            for (final f in _facturas)
              Marker(
                point: _punto(f),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => _mostrarFactura(f),
                  child: Icon(Icons.location_on,
                      size: 44, color: colorEstado(f['estado_dgii']?.toString())),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
