import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Modo claro / oscuro, recordado entre sesiones.
class TemaService {
  static final modo = ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    switch (p.getString('tema')) {
      case 'dark':
        modo.value = ThemeMode.dark;
        break;
      case 'light':
        modo.value = ThemeMode.light;
        break;
      default:
        modo.value = ThemeMode.system;
    }
  }

  static Future<void> cambiar(ThemeMode m) async {
    modo.value = m;
    final p = await SharedPreferences.getInstance();
    await p.setString('tema', m == ThemeMode.dark ? 'dark' : 'light');
  }
}
