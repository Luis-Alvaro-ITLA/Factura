import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class NuevaPreguntaScreen extends StatefulWidget {
  const NuevaPreguntaScreen({super.key});

  @override
  State<NuevaPreguntaScreen> createState() => _NuevaPreguntaScreenState();
}

class _NuevaPreguntaScreenState extends State<NuevaPreguntaScreen> {
  final _form = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _contenido = TextEditingController();
  bool _enviando = false;

  Future<void> _enviar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _enviando = true);
    try {
      await ApiService.post('/foro/preguntas', body: {
        'titulo': _titulo.text.trim(),
        'contenido': _contenido.text.trim(),
      });
      if (!mounted) return;
      mensaje(context, 'Pregunta publicada.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva pregunta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _titulo,
                decoration: const InputDecoration(labelText: 'Titulo'),
                validator: (v) => requerido(v, 'El titulo'),
              ),
              TextFormField(
                controller: _contenido,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Describe tu pregunta'),
                validator: (v) => requerido(v, 'La descripcion'),
              ),
              const SizedBox(height: 24),
              _enviando
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: _enviar, child: const Text('Publicar')),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
