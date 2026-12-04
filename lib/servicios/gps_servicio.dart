import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// Acceso al GPS (RF-05) con geolocator.
class GpsServicio {
  static Future<bool> servicioActivo() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  static Future<void> abrirAjustesUbicacion() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }

  /// Última posición conocida o una nueva lectura (máx. 10 s).
  static Future<Position?> posicionActual() async {
    try {
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) return ultima;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 10));
    } catch (_) {
      return null;
    }
  }

  /// Flujo de posiciones durante el entrenamiento.
  /// En Android usa un servicio en primer plano (notificación) para que la
  /// ruta se siga registrando con la pantalla apagada.
  /// distanceFilter de 3 m evita lecturas inútiles y ahorra batería (RNF-01).
  static Stream<Position> flujo({bool segundoPlano = true}) {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3,
          intervalDuration: const Duration(seconds: 2),
          foregroundNotificationConfig: segundoPlano
              ? const ForegroundNotificationConfig(
                  notificationTitle: 'Stepora Fit',
                  notificationText: 'Registrando tu entrenamiento',
                  enableWakeLock: true,
                )
              : null,
        ),
      );
    }
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 3,
      ),
    );
  }

  static double distancia(
          double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
}
