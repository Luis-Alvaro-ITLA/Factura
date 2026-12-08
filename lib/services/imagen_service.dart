import 'dart:io';

import 'package:image_picker/image_picker.dart';

import 'api_service.dart';

const _maxBytes = 6 * 1024 * 1024; // limite del API: 6 MB

/// Abre la camara o la galeria y devuelve la imagen YA comprimida (max. 1600 px de lado y calidad 80). Devuelve null si el usuario cancela.
Future<File?> elegirImagen(ImageSource fuente) async {
  final x = await ImagePicker().pickImage(
    source: fuente,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 80,
  );
  if (x == null) return null;
  final archivo = File(x.path);
  if (await archivo.length() > _maxBytes) {
    throw ApiException('La imagen pesa mas de 6 MB. Elige otra.');
  }
  return archivo;
}
