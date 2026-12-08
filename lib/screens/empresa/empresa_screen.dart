import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../services/imagen_service.dart';
import '../../utils.dart';

class EmpresaScreen extends StatefulWidget {
  const EmpresaScreen({super.key});

  @override
  State<EmpresaScreen> createState() => _EmpresaScreenState();
}

class _EmpresaScreenState extends State<EmpresaScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _comercial = TextEditingController();
  final _direccion = TextEditingController();
  final _telefono = TextEditingController();
  final _correo = TextEditingController();
  final _web = TextEditingController();

  Map<String, dynamic>? _e;
  bool _cargando = true;
  bool _ocupado = false;
  String? _error;
  int _versionLogo = 0; // Para evitar que se cargue el logo viejo si se actualiza.

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    for (final c in [_nombre, _comercial, _direccion, _telefono, _correo, _web]) {
      c.dispose();
    }
    super.dispose();
  }

  void _llenar(Map<String, dynamic> e) {
    _e = e;
    _nombre.text = e['nombre']?.toString() ?? '';
    _comercial.text = e['nombre_comercial']?.toString() ?? '';
    _direccion.text = e['direccion']?.toString() ?? '';
    _telefono.text = e['telefono']?.toString() ?? '';
    _correo.text = e['correo']?.toString() ?? '';
    _web.text = e['sitio_web']?.toString() ?? '';
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/empresa');
      if (!mounted) return;
      setState(() => _llenar(Map<String, dynamic>.from(r['empresa'] as Map)));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _ocupado = true);
    try {
      final r = await ApiService.put('/empresa', body: {
        'nombre': _nombre.text.trim(),
        'nombre_comercial': _comercial.text.trim(),
        'direccion': _direccion.text.trim(),
        'telefono': _telefono.text.trim(),
        'correo': _correo.text.trim(),
        'sitio_web': _web.text.trim(),
      });
      if (!mounted) return;
      setState(() => _llenar(Map<String, dynamic>.from(r['empresa'] as Map)));
      mensaje(context, r['mensaje']?.toString() ?? 'Datos guardados.');
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _cambiarLogo(ImageSource fuente) async {
    try {
      final archivo = await elegirImagen(fuente);
      if (archivo == null) return;
      setState(() => _ocupado = true);
      await ApiService.subirArchivo('/empresa/logo', archivo, campo: 'logo');
      _versionLogo++;
      await _cargar();
      if (mounted) mensaje(context, 'Logo actualizado.');
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _quitarLogo() async {
    setState(() => _ocupado = true);
    try {
      await ApiService.delete('/empresa/logo');
      _versionLogo++;
      await _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _restablecer() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Restablecer'),
        content: const Text(
            'Los PDF volveran a imprimir tu nombre y correo de usuario. '
            'El logo se conserva.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restablecer')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _ocupado = true);
    try {
      await ApiService.delete('/empresa');
      await _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  String? _urlLogo() {
    final propio = _e?['logo_url']?.toString();
    final url = (propio != null && propio.isNotEmpty)
        ? propio
        : _e?['logo_por_defecto_url']?.toString();
    if (url == null || url.isEmpty) return null;
    final abs = ApiService.absoluta(url);
    return _versionLogo > 0 && !abs.contains('?') ? '$abs?v=$_versionLogo' : abs;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi empresa')),
      body: _cargando && _e == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _e == null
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
              : _contenido(),
    );
  }

  Widget _contenido() {
    final e = _e!;
    final logo = _urlLogo();
    final tieneLogoPropio = (e['logo_url'] ?? '').toString().isNotEmpty;
    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: logo == null
                  ? const Icon(Icons.business, size: 64)
                  : Image.network(logo,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.business, size: 64)),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              tieneLogoPropio ? 'Logo propio' : 'Logo por defecto',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          if (_ocupado)
            const Center(child: CircularProgressIndicator())
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _cambiarLogo(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Galeria'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _cambiarLogo(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: const Text('Camara'),
                ),
                if (tieneLogoPropio)
                  TextButton(
                      onPressed: _quitarLogo, child: const Text('Quitar logo')),
              ],
            ),
          const Divider(height: 32),
          if (e['configurada'] != true)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Aun no has configurado tu empresa: los PDF imprimen tu nombre '
                'y correo de usuario.',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ),
          Form(
            key: _form,
            child: Column(
              children: [
                TextFormField(
                  controller: _nombre,
                  maxLength: 120,
                  decoration:
                      const InputDecoration(labelText: 'Razon social'),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Minimo 2 caracteres'
                      : null,
                ),
                TextFormField(
                  controller: _comercial,
                  decoration:
                      const InputDecoration(labelText: 'Nombre comercial'),
                ),
                TextFormField(
                  controller: _direccion,
                  decoration: const InputDecoration(labelText: 'Direccion'),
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
                  controller: _web,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'Sitio web'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.badge),
            title: const Text('RNC impreso en las facturas'),
            subtitle: Text(e['rnc_impreso']?.toString() ?? '-'),
          ),
          if ((e['actualizado'] ?? '').toString().isNotEmpty)
            Text('Ultima actualizacion: ${fechaCorta(e['actualizado']?.toString())}',
                style: const TextStyle(fontSize: 12)),
          if ((e['nota'] ?? '').toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(e['nota'].toString(),
                  style: const TextStyle(fontSize: 12)),
            ),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: _ocupado ? null : _guardar,
              child: const Text('Guardar cambios')),
          TextButton(
              onPressed: _ocupado ? null : _restablecer,
              child: const Text('Restablecer datos')),
        ],
      ),
    );
  }
}
