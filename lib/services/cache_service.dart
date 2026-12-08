import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Guarda en el telefono las ultimas respuestas del API para uso sin internet.
/// Claves: 'cache:u:<url>' (datos privados del usuario) y
///         'cache:p:<url>' (contenido publico: noticias, videos, tasas...).
class CacheService {
  static const _prefijo = 'cache:';

  static Future<void> guardar(String clave, Map<String, dynamic> data) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('$_prefijo$clave', jsonEncode(data));
    } catch (_) {
      // si falla el guardado, la app sigue funcionando normal
    }
  }

  static Future<Map<String, dynamic>?> leer(String clave) async {
    try {
      final p = await SharedPreferences.getInstance();
      final s = p.getString('$_prefijo$clave');
      if (s == null) return null;
      return Map<String, dynamic>.from(jsonDecode(s) as Map);
    } catch (_) {
      return null;
    }
  }

  /// Borra la cache privada (al cerrar sesion) para no mezclar usuarios.
  static Future<void> limpiarPrivada() async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().where((k) => k.startsWith('${_prefijo}u:'))) {
      await p.remove(k);
    }
  }
}
