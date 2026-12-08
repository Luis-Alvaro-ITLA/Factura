import 'package:geolocator/geolocator.dart';

import 'api_service.dart';

/// Obtiene la ubicacion real del telefono (pide permiso si hace falta).
Future<Position> obtenerPosicion() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw ApiException('Activa el GPS del telefono para emitir la factura.');
  }
  var permiso = await Geolocator.checkPermission();
  if (permiso == LocationPermission.denied) {
    permiso = await Geolocator.requestPermission();
  }
  if (permiso == LocationPermission.denied ||
      permiso == LocationPermission.deniedForever) {
    throw ApiException(
        'Se necesita el permiso de ubicacion para emitir facturas.');
  }
  try {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  } catch (_) {
    throw ApiException('No se pudo obtener la ubicacion. Intenta de nuevo.');
  }
}
