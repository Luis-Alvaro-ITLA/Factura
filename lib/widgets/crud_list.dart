import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../utils.dart';

class CrudList extends StatefulWidget {
  final String titulo;
  final String ruta; // ej. '/clientes'
  final String claveLista; // ej. 'clientes' (campo del JSON con la lista)
  final String Function(Map<String, dynamic>) tituloItem;
  final String Function(Map<String, dynamic>) subtituloItem;
  final Widget Function(Map<String, dynamic>? item) formulario;

  const CrudList({
    super.key,
    required this.titulo,
    required this.ruta,
    required this.claveLista,
    required this.tituloItem,
    required this.subtituloItem,
    required this.formulario,
  });

  @override
  State<CrudList> createState() => _CrudListState();
}

class _CrudListState extends State<CrudList> {
  final _items = <Map<String, dynamic>>[];
  final _scroll = ScrollController();
  final _buscar = TextEditingController();
  Timer? _debounce;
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
    _debounce?.cancel();
    _scroll.dispose();
    _buscar.dispose();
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
      final q = _buscar.text.trim();
      final r = await ApiService.get(widget.ruta, query: {
        'pagina': '$_pagina',
        'por_pagina': '20',
        if (q.isNotEmpty) 'q': q,
      });
      if (!mounted || id != _reqId) return;
      final lista = (r[widget.claveLista] as List)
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

  void _alCambiarBusqueda(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _recargar);
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? item]) async {
    final guardado = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => widget.formulario(item)));
    if (guardado == true) _recargar();
  }

  Future<void> _eliminar(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Eliminar'),
        content: Text('Eliminar "${widget.tituloItem(item)}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ApiService.delete('${widget.ruta}/${item['id']}');
      if (!mounted) return;
      setState(() {
        _items.remove(item);
        _total--;
      });
      mensaje(context, 'Eliminado.');
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _abrirFormulario(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscar,
              onChanged: _alCambiarBusqueda,
              decoration: const InputDecoration(
                hintText: 'Buscar...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(child: _cuerpo()),
        ],
      ),
    );
  }

  Widget _cuerpo() {
    if (_items.isEmpty) {
      if (_cargando) return const Center(child: CircularProgressIndicator());
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error ?? 'No hay resultados.'),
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
          final it = _items[i];
          return ListTile(
            title: Text(widget.tituloItem(it)),
            subtitle: Text(widget.subtituloItem(it)),
            onTap: () => _abrirFormulario(it),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _eliminar(it),
            ),
          );
        },
      ),
    );
  }
}
