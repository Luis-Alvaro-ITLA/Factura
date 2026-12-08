import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import 'noticia_detalle_screen.dart';

class NoticiasScreen extends StatefulWidget {
  const NoticiasScreen({super.key});

  @override
  State<NoticiasScreen> createState() => _NoticiasScreenState();
}

class _NoticiasScreenState extends State<NoticiasScreen> {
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
      final r = await ApiService.get('/noticias',
          query: {'pagina': '$_pagina', 'por_pagina': '10'},
          soloMatricula: true);
      if (!mounted || id != _reqId) return;
      final lista = (r['noticias'] as List)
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
      appBar: AppBar(title: const Text('Noticias')),
      body: _items.isEmpty
          ? Center(
              child: _cargando
                  ? const CircularProgressIndicator()
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'No hay noticias.'),
                        if (_error != null)
                          TextButton(
                              onPressed: _recargar,
                              child: const Text('Reintentar')),
                      ],
                    ),
            )
          : RefreshIndicator(
              onRefresh: _recargar,
              child: ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                itemCount: _items.length + (_cargando ? 1 : 0),
                itemBuilder: (_, i) {
                  if (i >= _items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return _tarjeta(_items[i]);
                },
              ),
            ),
    );
  }

  Widget _tarjeta(Map<String, dynamic> n) {
    final imagen = limpiarUrl(n['imagen']?.toString());
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => NoticiaDetalleScreen(noticia: n))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imagen.isNotEmpty)
              CachedNetworkImage(
                imageUrl: imagen,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox(
                    height: 170, child: Center(child: Icon(Icons.broken_image))),
                placeholder: (_, __) => const SizedBox(
                    height: 170,
                    child: Center(child: CircularProgressIndicator())),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(n['titulo']?.toString() ?? '',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(fechaCorta(n['fecha']?.toString()),
                      style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(n['descripcion']?.toString() ?? '',
                      maxLines: 3, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
