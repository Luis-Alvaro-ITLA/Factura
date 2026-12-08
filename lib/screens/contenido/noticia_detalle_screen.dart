import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/api_service.dart';
import '../../utils.dart';

class NoticiaDetalleScreen extends StatefulWidget {
  final Map<String, dynamic> noticia; // datos basicos de la lista
  const NoticiaDetalleScreen({super.key, required this.noticia});

  @override
  State<NoticiaDetalleScreen> createState() => _NoticiaDetalleScreenState();
}

class _NoticiaDetalleScreenState extends State<NoticiaDetalleScreen> {
  String? _contenido;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final r = await ApiService.get('/noticias/${widget.noticia['id']}',
          soloMatricula: true);
      final n = (r['noticia'] ?? r) as Map;
      if (mounted) setState(() => _contenido = n['contenido']?.toString());
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _abrirSitio() async {
    final url = widget.noticia['url']?.toString();
    if (url == null) return;
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) mensaje(context, 'No se pudo abrir el enlace.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.noticia;
    final imagen = limpiarUrl(n['imagen']?.toString());
    return Scaffold(
      appBar: AppBar(title: const Text('Noticia')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (imagen.isNotEmpty)
            CachedNetworkImage(
                imageUrl: imagen,
                errorWidget: (_, __, ___) => const SizedBox.shrink()),
          const SizedBox(height: 12),
          Text(n['titulo']?.toString() ?? '',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(fechaCorta(n['fecha']?.toString())),
          const SizedBox(height: 16),
          if (_cargando)
            const Center(child: CircularProgressIndicator())
          else
            Text((_contenido != null && _contenido!.isNotEmpty)
                ? _contenido!
                : (n['descripcion']?.toString() ?? '')),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _abrirSitio,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Leer en el sitio original'),
          ),
        ],
      ),
    );
  }
}
