import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  final _clave2 = TextEditingController();
  bool _cargando = false;

  Future<void> _registrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await ApiService.post('/usuarios', body: {
        'nombre': _nombre.text.trim(),
        'apellido': _apellido.text.trim(),
        'correo': _correo.text.trim(),
        'clave': _clave.text,
      });
      if (!mounted) return;
      mensaje(context, 'Cuenta creada. Ya puedes iniciar sesion.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => requerido(v, 'El nombre'),
              ),
              TextFormField(
                controller: _apellido,
                decoration: const InputDecoration(labelText: 'Apellido'),
                validator: (v) => requerido(v, 'El apellido'),
              ),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: validarCorreo,
              ),
              TextFormField(
                controller: _clave,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Clave (min. 6)'),
                validator: validarClave,
              ),
              TextFormField(
                controller: _clave2,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Repetir clave'),
                validator: (v) =>
                    v != _clave.text ? 'Las claves no coinciden' : null,
              ),
              const SizedBox(height: 24),
              _cargando
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: _registrar,
                          child: const Text('Registrarme')),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
