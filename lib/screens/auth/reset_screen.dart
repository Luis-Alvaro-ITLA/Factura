import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});

  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _cargando = false;
  String? _claveTemporal;

  Future<void> _resetear() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _claveTemporal = null;
    });
    try {
      final r = await ApiService.post('/auth/reset',
          body: {'correo': _correo.text.trim()});
      setState(() => _claveTemporal = r['clave_temporal']?.toString());
      if (_claveTemporal == null && mounted) {
        mensaje(context, r['mensaje']?.toString() ?? 'Correo no encontrado.',
            error: true);
      }
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar clave')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Form(
              key: _form,
              child: TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: validarCorreo,
              ),
            ),
            const SizedBox(height: 24),
            _cargando
                ? const CircularProgressIndicator()
                : SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _resetear,
                        child: const Text('Generar clave temporal')),
                  ),
            if (_claveTemporal != null) ...[
              const SizedBox(height: 32),
              const Text('Tu clave temporal (valida 1 hora, un solo uso):'),
              const SizedBox(height: 8),
              SelectableText(
                _claveTemporal!,
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                  'Inicia sesion con ella. La app te obligara a cambiarla.',
                  textAlign: TextAlign.center),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Ir a iniciar sesion'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
