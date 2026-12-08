import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/tema_service.dart';
import '../../utils.dart';
import '../auth/cambiar_clave_screen.dart';
import '../clientes/clientes_screen.dart';
import '../contenido/noticias_screen.dart';
import '../contenido/videos_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../empresa/empresa_screen.dart';
import '../foro/foro_screen.dart';
import '../facturas/emitir_factura_screen.dart';
import '../facturas/mis_facturas_screen.dart';
import '../auth/login_screen.dart';
import '../perfil/perfil_screen.dart';
import '../productos/productos_screen.dart';
import '../tasas/tasas_screen.dart';
import '../verificacion/verificar_qr_screen.dart';

/// Pantalla principal por el momento (Nota: Reempplazar con el dashboard más tarde, porque es el que debe aparecer primero).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _usuario;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
  }

  Future<void> _cargarUsuario() async {
    try {
      final r = await ApiService.get('/auth/me');
      setState(() => _usuario = (r['usuario'] ?? r) as Map<String, dynamic>);
    } catch (e) {
      if (mounted) mensaje(context, e.toString(), error: true);
    }
  }

  Future<void> _cerrarSesion() async {
    try {
      await ApiService.post('/auth/logout');
    } catch (_) {
      // aunque falle el API, se cierra la sesion local
    }
    await ApiService.borrarSesion();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final nombre = _usuario == null
        ? '...'
        : '${_usuario!['nombre'] ?? ''} ${_usuario!['apellido'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('Inicio')),
      drawer: Drawer(
        child: ListView(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(nombre),
              accountEmail: Text(_usuario?['correo']?.toString() ?? ''),
              currentAccountPicture: CircleAvatar(
                backgroundImage: (_usuario?['foto_url'] ?? '').toString().isNotEmpty
                    ? NetworkImage(
                        ApiService.absoluta(_usuario!['foto_url'].toString()))
                    : null,
                child: (_usuario?['foto_url'] ?? '').toString().isNotEmpty
                    ? null
                    : const Icon(Icons.person),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart),
              title: const Text('Dashboard'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const DashboardScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Emitir factura'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const EmitirFacturaScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text('Mis facturas'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const MisFacturasScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Clientes'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ClientesScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.inventory_2),
              title: const Text('Productos'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProductosScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_scanner),
              title: const Text('Verificar factura (QR)'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const VerificarQrScreen())),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.newspaper),
              title: const Text('Noticias'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NoticiasScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.play_circle),
              title: const Text('Videos'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const VideosScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.forum),
              title: const Text('Foro'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ForoScreen())),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.currency_exchange),
              title: const Text('Tasas de cambio'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TasasScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.business),
              title: const Text('Mi empresa'),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const EmpresaScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle),
              title: const Text('Mi perfil'),
              onTap: () async {
                await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PerfilScreen()));
                _cargarUsuario();
              },
            ),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode),
              title: const Text('Modo oscuro'),
              value: Theme.of(context).brightness == Brightness.dark,
              onChanged: (v) =>
                  TemaService.cambiar(v ? ThemeMode.dark : ThemeMode.light),
            ),
            ListTile(
              leading: const Icon(Icons.lock),
              title: const Text('Cambiar clave'),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const CambiarClaveScreen())),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Cerrar sesion'),
              onTap: _cerrarSesion,
            ),
          ],
        ),
      ),
      body: Center(child: Text('Hola, $nombre')),
    );
  }
}
