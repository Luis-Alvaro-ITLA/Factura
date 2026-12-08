import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import 'nueva_pregunta_screen.dart';
import 'pregunta_detalle_screen.dart';

class ForoScreen extends StatefulWidget {
  const ForoScreen({super.key});

  @override
  State<ForoScreen> createState() => _ForoScreenState();
}

class _ForoScreenState extends State<ForoScreen> {
  final _items = <Map<String, dynamic>>[];
  final _scroll = ScrollController();
  final _buscar = TextEditingController();
  Timer? _debounce;
  int _pagina = 1;
  int _total = 0;
  int _reqId = 0;
  bool _cargando = false;
  bool _fin = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200 &&
          !_cargando &&
          !_fin) {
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
      _fin = false;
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
      final r = await ApiService.get('/foro/preguntas',
          query: {'pagina': '$_pagina', if (q.isNotEmpty) 'buscar': q},
          soloMatricula: true);
      if (!mounted || id != _reqId) return;
      final lista = (r['preguntas'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      setState(() {
        _items.addAll(lista);
        _total = (r['total'] as num?)?.toInt() ?? _items.length;
        _pagina++;
        // Termina cuando ya llegaron todas o cuando una pagina viene vacia
        _fin = lista.isEmpty || _items.length >= _total;
      });
    } catch (e) {
      if (mounted && id == _reqId) setState(() => _error = e.toString());
    } finally {
      if (mounted && id == _reqId) setState(() => _cargando = false);
    }
  }

  Future<void> _nuevaPregunta() async {
    if (!ApiService.haySesion) return;
    final creada = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const NuevaPreguntaScreen()));
    if (creada == true) _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foro')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _nuevaPregunta,
        icon: const Icon(Icons.edit),
        label: const Text('Preguntar'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _buscar,
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 500), _recargar);
              },
              decoration: const InputDecoration(
                hintText: 'Buscar preguntas...',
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
            Text(_error ?? 'No hay preguntas todavia.'),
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
          final p = _items[i];
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.help_outline)),
            title: Text(p['titulo']?.toString() ?? ''),
            subtitle: Text(
                '${p['autor'] ?? 'Anonimo'} · ${fechaCorta(p['creado']?.toString())} · ${p['total_respuestas'] ?? 0} respuestas'),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      PreguntaDetalleScreen(id: p['id'].toString())));
              if (mounted) _recargar(); // pudo cambiar el numero de respuestas
            },
          );
        },
      ),
    );
  }
}
