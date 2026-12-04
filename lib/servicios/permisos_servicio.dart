import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/tema.dart';

/// Información que se muestra en el diálogo explicativo antes de pedir un permiso.
class InfoPermiso {
  final Permission permiso;
  final String titulo;
  final String explicacion;
  final IconData icono;
  final bool opcional;

  const InfoPermiso(this.permiso, this.titulo, this.explicacion, this.icono,
      {this.opcional = false});
}

/// Permisos en tiempo de ejecución con diálogos informativos (RNF-02).
class PermisosServicio {
  static const ubicacion = InfoPermiso(
    Permission.locationWhenInUse,
    'Ubicación (GPS)',
    'Para trazar tu ruta en el mapa y medir distancia y velocidad mientras entrenas.',
    Icons.location_on_outlined,
  );

  static const actividad = InfoPermiso(
    Permission.activityRecognition,
    'Actividad física',
    'Para contar tus pasos con el podómetro del celular.',
    Icons.directions_walk,
  );

  static const notificaciones = InfoPermiso(
    Permission.notification,
    'Notificaciones',
    'Para mostrar que tu entrenamiento sigue activo cuando apagas la pantalla.',
    Icons.notifications_outlined,
    opcional: true,
  );

  static const ubicacionSegundoPlano = InfoPermiso(
    Permission.locationAlways,
    'Ubicación en segundo plano',
    'Para seguir registrando tu ruta aunque uses otra app. En la siguiente '
        'pantalla elige "Permitir todo el tiempo".',
    Icons.share_location_outlined,
    opcional: true,
  );

  static Future<PermissionStatus> estado(InfoPermiso info) =>
      info.permiso.status;

  /// Revisa el permiso; si falta, explica para qué sirve y lo pide.
  /// Devuelve true si quedó concedido.
  static Future<bool> solicitar(BuildContext context, InfoPermiso info) async {
    try {
      var estado = await info.permiso.status;
      if (estado.isGranted || estado.isLimited) return true;

      // La ubicación en segundo plano solo se puede pedir con la normal concedida.
      if (info.permiso == Permission.locationAlways &&
          !(await Permission.locationWhenInUse.isGranted)) {
        if (!context.mounted) return false;
        final ok = await solicitar(context, ubicacion);
        if (!ok) return false;
      }

      if (!context.mounted) return false;

      if (estado.isPermanentlyDenied) {
        final ir = await _dialogo(
          context,
          info,
          'Negaste este permiso antes. Para activarlo abre Ajustes > Permisos.',
          'Abrir ajustes',
        );
        if (ir == true) await openAppSettings();
        return false;
      }

      final aceptar =
          await _dialogo(context, info, info.explicacion, 'Permitir');
      if (aceptar != true) return false;

      estado = await info.permiso.request();
      return estado.isGranted || estado.isLimited;
    } catch (_) {
      // Algunos celulares viejos no reconocen ciertos permisos (RNF-04).
      return false;
    }
  }

  static Future<bool?> _dialogo(
      BuildContext context, InfoPermiso info, String texto, String boton) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(info.icono, size: 40, color: Colores.azulClaro),
        title: Text(info.titulo),
        content: Text(texto, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ahora no'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(boton),
          ),
        ],
      ),
    );
  }
}
