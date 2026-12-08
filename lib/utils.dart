import 'package:flutter/material.dart';

void mensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: error ? Colors.red[700] : null,
    ));
}

String? validarCorreo(String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Escribe tu correo';
  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) {
    return 'Correo no valido';
  }
  return null;
}

String? validarClave(String? v) {
  if (v == null || v.isEmpty) return 'Escribe la clave';
  if (v.length < 6) return 'Minimo 6 caracteres';
  return null;
}

String? requerido(String? v, [String campo = 'Este campo']) =>
    (v == null || v.trim().isEmpty) ? '$campo es obligatorio' : null;
String dinero(num? n) => 'RD\$ ${(n ?? 0).toStringAsFixed(2)}';

/// Algunas URLs del API traen entidades HTML (&#038;) que rompen la carga.
String limpiarUrl(String? u) =>
    (u ?? '').replaceAll('&#038;', '&').replaceAll('&amp;', '&');

/// '2026-11-30T13:05:31' -> '30/11/2026'
String fechaCorta(String? iso) {
  if (iso == null || iso.length < 10) return iso ?? '';
  final p = iso.substring(0, 10).split('-');
  return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
}
