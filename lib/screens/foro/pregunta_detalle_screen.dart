import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class PreguntaDetalleScreen extends StatefulWidget {
  final String id;
  const PreguntaDetalleScreen({super.key, required this.id});

  @override
  State<PreguntaDetalleScreen> createState() => _PreguntaDetalleScreenState();
}

class _PreguntaDetalleScreenState extends State<PreguntaDetalleScreen> {
  final _respuesta = TextEditingController();
  Map<String, dynamic>? _p;
  bool _cargando = true;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _respuesta.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/foro/preguntas/${widget.id}',
          soloMatricula: true);
      if (!mounted) return;
      setState(() => _p = Map<String, dynamic>.from(r['pregunta'] as Map));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _responder() async {
    final texto = _respuesta.text.trim();
    if (texto.isEmpty) {
      mensaje(context, 'Escribe tu respuesta.', error: true);
      return;
    }
    setState(() => _enviando = true);
    try {
      await ApiService.post('/foro/preguntas/${widget.id}/respuestas',
          body: {'contenido': texto});
      _respuesta.clear();
      FocusManager.instance.primaryFocus?.unfocus();
      await _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pregunta')),
      body: _cargando && _p == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _p == null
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
              : Column(
                  children: [
                    Expanded(child: _contenido()),
                    _barraRespuesta(),
                  ],
                ),
    );
  }

  Widget _contenido() {
    final p = _p!;
    final respuestas = ((p['respuestas'] as List?) ?? []).cast<Map>();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(p['titulo']?.toString() ?? '',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('${p['autor'] ?? 'Anonimo'} · ${fechaCorta(p['creado']?.toString())}',
            style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 12),
        Text(p['contenido']?.toString() ?? ''),
        const Divider(height: 32),
        Text('${respuestas.length} respuestas',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (respuestas.isEmpty) const Text('Aun nadie ha respondido. Se el primero.'),
        for (final r in respuestas)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r['contenido']?.toString() ?? ''),
                  const SizedBox(height: 6),
                  Text(
                      '${r['autor'] ?? 'Anonimo'} · ${fechaCorta(r['creado']?.toString())}',
                      style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _barraRespuesta() => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _respuesta,
                  minLines: 1,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Escribe una respuesta...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _enviando
                  ? const SizedBox(
                      width: 40,
                      height: 40,
                      child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(strokeWidth: 2)))
                  : IconButton.filled(
                      onPressed: _responder, icon: const Icon(Icons.send)),
            ],
          ),
        ),
      );
}
