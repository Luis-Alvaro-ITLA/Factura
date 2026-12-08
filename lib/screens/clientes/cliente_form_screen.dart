import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class ClienteFormScreen extends StatefulWidget {
  final Map<String, dynamic>? cliente; // null = crear
  const ClienteFormScreen({super.key, this.cliente});

  @override
  State<ClienteFormScreen> createState() => _ClienteFormScreenState();
}

class _ClienteFormScreenState extends State<ClienteFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _nombre = _ctrl('nombre');
  late final _rnc = _ctrl('rnc');
  late final _comercial = _ctrl('nombre_comercial');
  late final _telefono = _ctrl('telefono');
  late final _correo = _ctrl('correo');
  late final _direccion = _ctrl('direccion');
  bool _guardando = false;
  bool _consultando = false;

  bool get _editando => widget.cliente != null;

  TextEditingController _ctrl(String campo) =>
      TextEditingController(text: widget.cliente?[campo]?.toString() ?? '');

  String? _validarRnc(String? v) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return null; // opcional
    if (!RegExp(r'^\d{9}$|^\d{11}$').hasMatch(t)) {
      return 'El RNC debe tener 9 u 11 digitos';
    }
    return null;
  }

  Future<void> _consultarRnc() async {
    final msg = _validarRnc(_rnc.text);
    if (_rnc.text.trim().isEmpty || msg != null) {
      mensaje(context, msg ?? 'Escribe un RNC para consultar.', error: true);
      return;
    }
    setState(() => _consultando = true);
    try {
      final r = await ApiService.get('/rnc/${_rnc.text.trim()}',
          soloMatricula: true);
      final c = r['contribuyente'] as Map<String, dynamic>;
      setState(() {
        _nombre.text = c['nombre']?.toString() ?? _nombre.text;
        _comercial.text = c['nombre_comercial']?.toString() ?? _comercial.text;
      });
      if (mounted) {
        mensaje(context, 'DGII: ${c['nombre']} (${c['estado'] ?? 'sin estado'})');
      }
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final body = <String, dynamic>{
        'nombre': _nombre.text.trim(),
        'nombre_comercial': _comercial.text.trim(),
        'telefono': _telefono.text.trim(),
        'correo': _correo.text.trim(),
        'direccion': _direccion.text.trim(),
      };
      if (_rnc.text.trim().isNotEmpty) body['rnc'] = _rnc.text.trim();
      if (!_editando) body.removeWhere((k, v) => v is String && v.isEmpty);

      if (_editando) {
        await ApiService.put('/clientes/${widget.cliente!['id']}', body: body);
      } else {
        await ApiService.post('/clientes', body: body);
      }
      if (!mounted) return;
      mensaje(context, _editando ? 'Cliente actualizado.' : 'Cliente creado.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar cliente' : 'Nuevo cliente')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rnc,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'RNC (opcional)'),
                      validator: _validarRnc,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _consultando
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : OutlinedButton(
                            onPressed: _consultarRnc,
                            child: const Text('Consultar DGII')),
                  ),
                ],
              ),
              TextFormField(
                controller: _nombre,
                decoration:
                    const InputDecoration(labelText: 'Nombre / Razon social'),
                validator: (v) => requerido(v, 'El nombre'),
              ),
              TextFormField(
                controller: _comercial,
                decoration:
                    const InputDecoration(labelText: 'Nombre comercial'),
              ),
              TextFormField(
                controller: _telefono,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefono'),
              ),
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Correo'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? null : validarCorreo(v),
              ),
              TextFormField(
                controller: _direccion,
                decoration: const InputDecoration(labelText: 'Direccion'),
              ),
              const SizedBox(height: 24),
              _guardando
                  ? const CircularProgressIndicator()
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                          onPressed: _guardar, child: const Text('Guardar')),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
