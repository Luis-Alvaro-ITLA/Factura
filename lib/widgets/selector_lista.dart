import 'dart:async';

import 'package:flutter/material.dart';

import '../services/api_service.dart';

/// Pantalla para elegir un elemento (cliente o producto) con busqueda. (Al tocar uno, se cierra y devuelve el Map elegido)
class SelectorLista extends StatefulWidget {
  final String titulo;
  final String ruta;
  final String claveLista;
  final Map<String, String> filtros;
  final String Function(Map<String, dynamic>) tituloItem;
  final String Function(Map<String, dynamic>) subtituloItem;

  const SelectorLista({
    super.key,
    required this.titulo,
    required this.ruta,
    required this.claveLista,
    required this.tituloItem,
    required this.subtituloItem,
    this.filtros = const {},
  });

  @override
  State<SelectorLista> createState() => _SelectorListaState();
}

class _SelectorListaState extends State<SelectorLista> {
  final _buscar = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _items = [];
  bool _cargando = true;
  String? _error;
  int _reqId = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _buscar.dispose();
    super.dispose();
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
        'por_pagina': '30',
        if (q.isNotEmpty) 'q': q,
        ...widget.filtros,
      });
      if (!mounted || id != _reqId) return;
      setState(() {
        _items = (r[widget.claveLista] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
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
      appBar: AppBar(title: Text(widget.titulo)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscar,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), _cargar);
              },
              decoration: const InputDecoration(
                hintText: 'Buscar...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!),
                            TextButton(
                                onPressed: _cargar,
                                child: const Text('Reintentar')),
                          ],
                        ),
                      )
                    : _items.isEmpty
                        ? const Center(child: Text('No hay resultados.'))
                        : ListView.builder(
                            itemCount: _items.length,
                            itemBuilder: (_, i) => ListTile(
                              title: Text(widget.tituloItem(_items[i])),
                              subtitle: Text(widget.subtituloItem(_items[i])),
                              onTap: () => Navigator.pop(context, _items[i]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
