import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class ProductoFormScreen extends StatefulWidget {
  final Map<String, dynamic>? producto; // null = crear
  const ProductoFormScreen({super.key, this.producto});

  @override
  State<ProductoFormScreen> createState() => _ProductoFormScreenState();
}

class _ProductoFormScreenState extends State<ProductoFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _nombre = _ctrl('nombre');
  late final _precio = _ctrl('precio');
  late final _codigo = _ctrl('codigo');
  late final _descripcion = _ctrl('descripcion');
  late final _categoria = _ctrl('categoria');
  late int _tasa = (widget.producto?['tasa_itbis'] as num?)?.toInt() ?? 18;
  late int _tipo = (widget.producto?['bien_servicio'] as num?)?.toInt() ?? 1;
  bool _guardando = false;

  bool get _editando => widget.producto != null;

  TextEditingController _ctrl(String campo) =>
      TextEditingController(text: widget.producto?[campo]?.toString() ?? '');

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      final body = <String, dynamic>{
        'nombre': _nombre.text.trim(),
        'precio': double.parse(_precio.text.trim().replaceAll(',', '.')),
        'tasa_itbis': _tasa,
        'bien_servicio': _tipo,
        'codigo': _codigo.text.trim(),
        'descripcion': _descripcion.text.trim(),
        'categoria': _categoria.text.trim(),
      };
      if (!_editando) body.removeWhere((k, v) => v is String && v.isEmpty);

      if (_editando) {
        await ApiService.put('/productos/${widget.producto!['id']}', body: body);
      } else {
        await ApiService.post('/productos', body: body);
      }
      if (!mounted) return;
      mensaje(context, _editando ? 'Producto actualizado.' : 'Producto creado.');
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
      appBar:
          AppBar(title: Text(_editando ? 'Editar producto' : 'Nuevo producto')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            children: [
              TextFormField(
                controller: _nombre,
                maxLength: 80,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (v) => requerido(v, 'El nombre'),
              ),
              TextFormField(
                controller: _precio,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Precio (sin ITBIS)'),
                validator: (v) {
                  final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (n == null) return 'Escribe un precio valido';
                  if (n <= 0) return 'El precio debe ser mayor que 0';
                  return null;
                },
              ),
              DropdownButtonFormField<int>(
                initialValue: _tasa,
                decoration: const InputDecoration(labelText: 'ITBIS'),
                items: const [
                  DropdownMenuItem(value: 18, child: Text('18%')),
                  DropdownMenuItem(value: 16, child: Text('16%')),
                  DropdownMenuItem(value: 0, child: Text('0% (exento)')),
                ],
                onChanged: (v) => setState(() => _tasa = v ?? 18),
              ),
              DropdownButtonFormField<int>(
                initialValue: _tipo,
                decoration: const InputDecoration(labelText: 'Tipo'),
                items: const [
                  DropdownMenuItem(value: 1, child: Text('Producto')),
                  DropdownMenuItem(value: 2, child: Text('Servicio')),
                ],
                onChanged: (v) => setState(() => _tipo = v ?? 1),
              ),
              TextFormField(
                controller: _codigo,
                decoration: const InputDecoration(labelText: 'Codigo (opcional)'),
              ),
              TextFormField(
                controller: _categoria,
                decoration:
                    const InputDecoration(labelText: 'Categoria (opcional)'),
              ),
              TextFormField(
                controller: _descripcion,
                decoration:
                    const InputDecoration(labelText: 'Descripcion (opcional)'),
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
