import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import 'cambiar_clave_screen.dart';
import '../home/home_screen.dart';
import 'register_screen.dart';
import 'reset_screen.dart';

class LoginScreen extends StatefulWidget {
  final bool expirada;
  const LoginScreen({super.key, this.expirada = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _clave = TextEditingController();
  bool _cargando = false;
  bool _ocultar = true;

  @override
  void initState() {
    super.initState();
    if (widget.expirada) {
      WidgetsBinding.instance.addPostFrameCallback((_) =>
          mensaje(context, 'Tu sesion expiro. Inicia sesion de nuevo.',
              error: true));
    }
  }

  Future<void> _entrar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      final r = await ApiService.post('/auth/login', body: {
        'correo': _correo.text.trim(),
        'clave': _clave.text,
      });
      await ApiService.guardarToken(r['token'] as String);
      if (!mounted) return;

      // Si entro con clave temporal, obligar a cambiarla
      final debeCambiar = r['debe_cambiar_clave'] == true;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => debeCambiar
                ? const CambiarClaveScreen(forzado: true)
                : const HomeScreen()),
        (_) => false,
      );
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Iniciar sesion')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo'),
                  validator: validarCorreo,
                ),
                TextFormField(
                  controller: _clave,
                  obscureText: _ocultar,
                  decoration: InputDecoration(
                    labelText: 'Clave',
                    suffixIcon: IconButton(
                      icon: Icon(
                          _ocultar ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _ocultar = !_ocultar),
                    ),
                  ),
                  validator: (v) => requerido(v, 'La clave'),
                ),
                const SizedBox(height: 24),
                _cargando
                    ? const CircularProgressIndicator()
                    : SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: _entrar, child: const Text('Entrar')),
                      ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const RegisterScreen())),
                  child: const Text('Crear cuenta'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ResetScreen())),
                  child: const Text('Olvide mi clave'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
