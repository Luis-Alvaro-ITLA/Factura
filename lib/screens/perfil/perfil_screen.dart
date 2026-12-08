import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_service.dart';
import '../../services/imagen_service.dart';
import '../../utils.dart';

class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  Map<String, dynamic>? _u;
  bool _cargando = true;
  bool _subiendo = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ApiService.get('/auth/me');
      if (!mounted) return;
      setState(() => _u = Map<String, dynamic>.from((r['usuario'] ?? r) as Map));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cambiarFoto(ImageSource fuente) async {
    try {
      final archivo = await elegirImagen(fuente);
      if (archivo == null) return;
      setState(() => _subiendo = true);
      await ApiService.subirArchivo('/auth/me/foto', archivo, campo: 'foto');
      await _cargar();
      if (mounted) mensaje(context, 'Foto actualizada.');
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  Future<void> _quitarFoto() async {
    setState(() => _subiendo = true);
    try {
      await ApiService.delete('/auth/me/foto');
      await _cargar();
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foto = _u?['foto_url']?.toString();
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: _cargando && _u == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _u == null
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
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 64,
                        backgroundImage: (foto != null && foto.isNotEmpty)
                            ? NetworkImage(ApiService.absoluta(foto))
                            : null,
                        child: (foto == null || foto.isEmpty)
                            ? const Icon(Icons.person, size: 64)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        '${_u?['nombre'] ?? ''} ${_u?['apellido'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Center(child: Text(_u?['correo']?.toString() ?? '')),
                    const SizedBox(height: 24),
                    if (_subiendo)
                      const Center(child: CircularProgressIndicator())
                    else ...[
                      FilledButton.icon(
                        onPressed: () => _cambiarFoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Tomar foto'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _cambiarFoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Elegir de la galeria'),
                      ),
                      if (foto != null && foto.isNotEmpty)
                        TextButton(
                            onPressed: _quitarFoto,
                            child: const Text('Quitar foto')),
                    ],
                  ],
                ),
    );
  }
}
