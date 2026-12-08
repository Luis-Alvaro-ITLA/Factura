import 'package:flutter/material.dart';

import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'services/api_service.dart';
import 'services/tema_service.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TemaService.cargar();

  // Si el token expira (401), volver al login desde cualquier pantalla.
  ApiService.onSessionExpired = () {
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen(expirada: true)),
      (_) => false,
    );
  };

  runApp(const MiApp());
}

class MiApp extends StatelessWidget {
  const MiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaService.modo,
      builder: (_, modo, __) => MaterialApp(
        title: 'Facturacion',
        navigatorKey: navigatorKey,
        themeMode: modo,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        // Franja inferior cuando se muestran datos guardados (sin internet)
        builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: ApiService.offline,
          builder: (_, offline, __) => Column(
            children: [
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: offline,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
              if (offline)
                Material(
                  color: Colors.orange[800],
                  child: SafeArea(
                    top: false,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.cloud_off, size: 16, color: Colors.white),
                          SizedBox(width: 8),
                          Text('Sin conexion: mostrando datos guardados',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        home: const _Arranque(),
      ),
    );
  }
}

/// Pantalla inicial: revisa si ya hay sesion guardada en el telefono.
class _Arranque extends StatefulWidget {
  const _Arranque();

  @override
  State<_Arranque> createState() => _ArranqueState();
}

class _ArranqueState extends State<_Arranque> {
  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final hay = await ApiService.cargarSesion();
    Widget destino = const LoginScreen();
    if (hay) {
      try {
        await ApiService.get('/auth/me'); // valida que el token siga vigente
        destino = const HomeScreen();
      } catch (e) {
        if (e is ApiException && e.sinConexion) {
          destino = const HomeScreen(); // sin internet: entrar con lo guardado
        } else {
          // 401 ya limpia la sesion y navega al login desde ApiService
          if (!ApiService.haySesion) return;
          destino = const LoginScreen();
        }
      }
    }
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => destino));
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
