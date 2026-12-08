import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'cache_service.dart';

/// Error legible que lanza el ApiService. Las pantallas solo muestran [mensaje].
class ApiException implements Exception {
  final String mensaje;
  final String? codigo;
  final int? status;
  final int? reintentarEn; // segundos, cuando el API responde 429
  final bool sinConexion; // true si fallo por falta de internet

  ApiException(this.mensaje,
      {this.codigo, this.status, this.reintentarEn, this.sinConexion = false});

  @override
  String toString() => mensaje;
}

class ApiService {
  static const String baseUrl = 'https://factura.ia3x.com/apix';

  // Mi matricula para la autorización (se usa ANTES del login).
  static const String matricula = '20210916';

  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'token';

  static String? _token;

  /// Se asigna en main.dart: se llama cuando el token expira (401).
  static void Function()? onSessionExpired;

  /// true mientras se muestran datos guardados por falta de internet.
  static final ValueNotifier<bool> offline = ValueNotifier(false);

  // ---------------- Sesion ----------------

  static Future<bool> cargarSesion() async {
    _token = await _storage.read(key: _tokenKey);
    return _token != null;
  }

  static Future<void> guardarToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<void> borrarSesion() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
    await CacheService.limpiarPrivada();
  }

  static bool get haySesion => _token != null;

  // ---------------- Headers ----------------

  // Sin sesion: matricula. Con sesion: solo el token (SIN "Bearer").
  static Map<String, String> _headers(
          {bool json = true, bool soloMatricula = false}) =>
      {
        'Authorization': soloMatricula ? matricula : (_token ?? matricula),
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
      };

  // ---------------- Metodos publicos ----------------

  /// GET con cache: si no hay internet devuelve la ultima respuesta guardada.
  /// [soloMatricula] = true para endpoints que piden la matricula (ej. /rnc).
  static Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? query, bool soloMatricula = false}) async {
    final uri = _uri(path, query: query);
    final publica = soloMatricula || _token == null;
    final clave = '${publica ? 'p' : 'u'}:$uri';
    try {
      final resp = await http
          .get(uri, headers: _headers(soloMatricula: soloMatricula))
          .timeout(const Duration(seconds: 20));
      final data = _procesar(resp);
      CacheService.guardar(clave, data);
      offline.value = false;
      return data;
    } on IOException {
      return _desdeCache(clave);
    } on http.ClientException {
      return _desdeCache(clave);
    } on TimeoutException {
      return _desdeCache(clave);
    }
  }

  static Future<Map<String, dynamic>> _desdeCache(String clave) async {
    final guardado = await CacheService.leer(clave);
    if (guardado != null) {
      offline.value = true;
      return guardado;
    }
    throw ApiException('Sin conexion a internet y no hay datos guardados.',
        sinConexion: true);
  }

  static Future<Map<String, dynamic>> post(String path,
          {Map<String, dynamic>? body}) =>
      _send('POST', path, body: body);

  static Future<Map<String, dynamic>> put(String path,
          {Map<String, dynamic>? body}) =>
      _send('PUT', path, body: body);

  static Future<Map<String, dynamic>> delete(String path) =>
      _send('DELETE', path);

  /// Subida de imagen (multipart). [campo] puede ser 'foto', 'archivo' o 'logo'.
  static Future<Map<String, dynamic>> subirArchivo(
    String path,
    File archivo, {
    String campo = 'foto',
    Map<String, String>? campos,
  }) async {
    try {
      final req = http.MultipartRequest('POST', _uri(path));
      req.headers.addAll(_headers(json: false));
      if (campos != null) req.fields.addAll(campos);
      req.files.add(await http.MultipartFile.fromPath(campo, archivo.path));
      final streamed = await req.send().timeout(const Duration(seconds: 60));
      final resp = await http.Response.fromStream(streamed);
      return _procesar(resp);
    } on IOException {
      throw _sinInternet();
    } on http.ClientException {
      throw _sinInternet();
    } on TimeoutException {
      throw _sinInternet();
    }
  }

  /// Descarga un archivo binario que exige autenticacion (ej. el PDF).
  static Future<List<int>> descargar(String path) async {
    try {
      final resp = await http
          .get(_uri(path), headers: _headers(json: false))
          .timeout(const Duration(seconds: 60));
      if (resp.statusCode != 200) _procesar(resp); // lanza el error legible
      return resp.bodyBytes;
    } on IOException {
      throw _sinInternet();
    } on http.ClientException {
      throw _sinInternet();
    } on TimeoutException {
      throw _sinInternet();
    }
  }

  /// Convierte una URL que puede venir relativa (/archivos/...) en absoluta.
  static String absoluta(String url) {
    if (url.startsWith('http')) return url;
    if (url.startsWith('/apix')) return 'https://factura.ia3x.com$url';
    return baseUrl + (url.startsWith('/') ? url : '/$url');
  }

  /// URL completa (por si necesitas abrirla en el navegador).
  static Uri uri(String path, {Map<String, String>? query}) =>
      _uri(path, query: query);

  // ---------------- Internos ----------------

  static ApiException _sinInternet() =>
      ApiException('Sin conexion a internet.', sinConexion: true);

  static Uri _uri(String path, {Map<String, String>? query}) {
    final u = Uri.parse('$baseUrl$path');
    return query == null ? u : u.replace(queryParameters: query);
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = _uri(path);
      final encoded = body == null ? null : jsonEncode(body);
      late http.Response resp;

      switch (method) {
        case 'POST':
          resp = await http
              .post(uri, headers: _headers(), body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'PUT':
          resp = await http
              .put(uri, headers: _headers(), body: encoded)
              .timeout(const Duration(seconds: 30));
          break;
        case 'DELETE':
          resp = await http
              .delete(uri, headers: _headers())
              .timeout(const Duration(seconds: 30));
          break;
      }
      final data = _procesar(resp);
      offline.value = false;
      return data;
    } on IOException {
      throw _sinInternet();
    } on http.ClientException {
      throw _sinInternet();
    } on TimeoutException {
      throw _sinInternet();
    }
  }

  static Map<String, dynamic> _procesar(http.Response resp) {
    Map<String, dynamic> data;
    try {
      final decoded = jsonDecode(utf8.decode(resp.bodyBytes));
      data = decoded is Map<String, dynamic> ? decoded : {'data': decoded};
    } catch (_) {
      throw ApiException('Respuesta invalida del servidor (${resp.statusCode}).',
          status: resp.statusCode);
    }

    // 401 con sesion activa = token expirado -> volver al login
    if (resp.statusCode == 401 && _token != null) {
      borrarSesion();
      onSessionExpired?.call();
      throw ApiException('Tu sesion expiro. Inicia sesion de nuevo.',
          status: 401);
    }

    // 429 = limite de uso: mostrar mensaje y esperar, sin reintentar en bucle
    if (resp.statusCode == 429) {
      final seg = int.tryParse('${data['reintentar_en']}');
      throw ApiException(
        data['error']?.toString() ??
            'Demasiadas solicitudes. Espera${seg != null ? ' $seg segundos' : ' un momento'}.',
        codigo: data['codigo']?.toString(),
        status: 429,
        reintentarEn: seg,
      );
    }

    if (data['ok'] == false || resp.statusCode >= 400) {
      throw ApiException(
        data['error']?.toString() ?? 'Error (${resp.statusCode}).',
        codigo: data['codigo']?.toString(),
        status: resp.statusCode,
      );
    }
    return data;
  }
}
