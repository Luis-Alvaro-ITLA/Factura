import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import 'detalle_factura_screen.dart';
import 'mapa_facturas_screen.dart';

Color colorEstado(String? estado) {
  switch (estado) {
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

class MisFacturasScreen extends StatefulWidget {
  const MisFacturasScreen({super.key});

  @override
  State<MisFacturasScreen> createState() => _MisFacturasScreenState();
}

class _MisFacturasScreenState extends State<MisFacturasScreen> {
  final _items = <Map<String, dynamic>>[];
  final _scroll = ScrollController();
  int _pagina = 1;
  int _total = 0;
  int _reqId = 0;
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
          !_cargando &&
          _items.length < _total) {
        _cargar();
      }
    });
    _recargar();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _recargar() {
    setState(() {
      _pagina = 1;
      _total = 0;
      _items.clear();
    });
    return _cargar();
  }

  Future<void> _cargar() async {
    final id = ++_reqId;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/facturas',
          query: {'pagina': '$_pagina', 'por_pagina': '20'});
      if (!mounted || id != _reqId) return;
      final lista = (r['facturas'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _items.addAll(lista);
        _total = (r['total'] as num?)?.toInt() ?? _items.length;
        _pagina++;
      });
    } catch (e) {
      if (mounted && id == _reqId) setState(() => _error = e.toString());
    } finally {
      if (mounted && id == _reqId) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis facturas'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map),
            tooltip: 'Ver en mapa',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const MapaFacturasScreen())),
          ),
        ],
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_items.isEmpty) {
      if (_cargando) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? 'Aun no has emitido facturas.'),
            if (_error != null)
              TextButton(onPressed: _recargar, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView.builder(
        controller: _scroll,
        itemCount: _items.length + (_cargando ? 1 : 0),
        itemBuilder: (_, i) {
          if (i >= _items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final f = _items[i];
          final receptor = (f['receptor'] as Map?)?['razon_social']?.toString();
          return ListTile(
            leading: Icon(Icons.receipt, color: colorEstado(f['estado_dgii']?.toString())),
            title: Text('${f['ncf'] ?? '-'} · ${dinero(f['total'] as num?)}'),
            subtitle: Text([
              f['tipo_nombre']?.toString() ?? 'e-CF ${f['tipo_ecf']}',
              f['fecha_emision']?.toString() ?? '',
              if (receptor != null && receptor.isNotEmpty) receptor,
              if (f['anulada'] == true) 'ANULADA',
            ].where((t) => t.isNotEmpty).join(' · ')),
            trailing: Text(
              f['estado_dgii']?.toString() ?? '',
              style: TextStyle(
                  color: colorEstado(f['estado_dgii']?.toString()), fontSize: 12),
            ),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DetalleFacturaScreen(id: f['id'].toString())));
              if (mounted) _recargar(); // el estado pudo cambiar
            },
          );
        },
      ),
    );
  }
}
