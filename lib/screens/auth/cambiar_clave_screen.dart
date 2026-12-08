import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';
import '../home/home_screen.dart';

class CambiarClaveScreen extends StatefulWidget {
  /// true cuando se entro con clave temporal: no se pide la actual
  /// y no se puede salir sin cambiarla.
  final bool forzado;
  const CambiarClaveScreen({super.key, this.forzado = false});

  @override
  State<CambiarClaveScreen> createState() => _CambiarClaveScreenState();
}

class _CambiarClaveScreenState extends State<CambiarClaveScreen> {
  final _form = GlobalKey<FormState>();
  final _actual = TextEditingController();
  final _nueva = TextEditingController();
  final _nueva2 = TextEditingController();
  bool _cargando = false;

  Future<void> _cambiar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await ApiService.post('/auth/cambiar-clave', body: {
        if (!widget.forzado) 'actual': _actual.text,
        'nueva': _nueva.text,
      });
      if (!mounted) return;
      mensaje(context, 'Clave cambiada correctamente.');
      if (widget.forzado) {
        Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !widget.forzado,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.forzado ? 'Debes cambiar tu clave' : 'Cambiar clave'),
          automaticallyImplyLeading: !widget.forzado,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              children: [
                if (!widget.forzado)
                  TextFormField(
                    controller: _actual,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Clave actual'),
                    validator: (v) => requerido(v, 'La clave actual'),
                  ),
                TextFormField(
                  controller: _nueva,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Nueva clave (min. 6)'),
                  validator: validarClave,
                ),
                TextFormField(
                  controller: _nueva2,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Repetir nueva clave'),
                  validator: (v) =>
                      v != _nueva.text ? 'Las claves no coinciden' : null,
                ),
                const SizedBox(height: 24),
                _cargando
                    ? const CircularProgressIndicator()
                    : SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: _cambiar,
                            child: const Text('Guardar')),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
