import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../datos/base_datos.dart';
import '../datos/modelos.dart';
import '../servicios/gps_servicio.dart';
import '../servicios/logros_servicio.dart';
import '../servicios/permisos_servicio.dart';
import 'actividad_controlador.dart';

enum EstadoEntreno { inactivo, activo, pausado }

enum EstadoGps { apagado, sinPermiso, buscando, bueno, debil, error }

/// Resultado que se muestra al finalizar.
class ResultadoEntreno {
  final Entrenamiento entrenamiento;
  final List<Logro> logrosNuevos;

  const ResultadoEntreno(this.entrenamiento, this.logrosNuevos);
}

/// Sesión de entrenamiento: cronómetro, GPS con ruta (RF-05) y pasos (RF-02).
class EntrenamientoControlador extends ChangeNotifier {
  EntrenamientoControlador._();
  static final EntrenamientoControlador instancia =
      EntrenamientoControlador._();

  final _actividad = ActividadControlador.instancia;

  EstadoEntreno estado = EstadoEntreno.inactivo;
  EstadoGps gps = EstadoGps.apagado;
  double? precisionGps;

  DateTime? _inicio;
  DateTime? _desde; // momento del último "reanudar"
  Duration _acumulado = Duration.zero;
  Timer? _reloj;
  StreamSubscription<Position>? _subGps;

  final List<PuntoRuta> ruta = [];
  Position? _ultima;
  double distanciaGps = 0;
  double velocidadKmh = 0;
  int pasos = 0;

  bool get enCurso => estado != EstadoEntreno.inactivo;

  Duration get tiempo {
    final desde = _desde;
    if (estado == EstadoEntreno.activo && desde != null) {
      return _acumulado + DateTime.now().difference(desde);
    }
    return _acumulado;
  }

  /// Si hay ruta GPS se usa; si no (sin GPS / sin permiso), se estima con pasos.
  double get distancia => ruta.length >= 2
      ? distanciaGps
      : pasos * _actividad.perfil.zancadaMetros;

  double get velocidadPromedio {
    final s = tiempo.inSeconds;
    if (s <= 0) return 0;
    return distancia / s * 3.6;
  }

  double get calorias =>
      _actividad.perfil.calorias(distancia, velocidadKmh: velocidadPromedio);

  // =========================================================

  /// Pide los permisos necesarios (con diálogos explicativos) e inicia.
  Future<void> iniciar(BuildContext context) async {
    if (enCurso) return;

    // Podómetro
    final pasosOk =
        await PermisosServicio.solicitar(context, PermisosServicio.actividad);
    if (pasosOk) await _actividad.reintentarPodometro();
    if (!context.mounted) return;

    // GPS
    var gpsOk =
        await PermisosServicio.solicitar(context, PermisosServicio.ubicacion);
    if (!context.mounted) return;
    if (gpsOk && !await GpsServicio.servicioActivo()) {
      if (!context.mounted) return;
      final abrir = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.location_off_outlined, size: 40),
          title: const Text('GPS apagado'),
          content: const Text(
              'Enciende la ubicación para dibujar tu ruta. Si no, la distancia se calculará con tus pasos.',
              textAlign: TextAlign.center),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Seguir sin GPS')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Encender')),
          ],
        ),
      );
      if (abrir == true) await GpsServicio.abrirAjustesUbicacion();
      gpsOk = await GpsServicio.servicioActivo();
    }
    if (!context.mounted) return;

    // Notificación del servicio en primer plano (opcional, Android 13+)
    if (gpsOk) {
      await PermisosServicio.solicitar(
          context, PermisosServicio.notificaciones);
    }

    _reiniciarDatos();
    _inicio = DateTime.now();
    _desde = _inicio;
    estado = EstadoEntreno.activo;
    _actividad.agregarOyentePasos(_alPaso);
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
    if (gpsOk) {
      _iniciarGps();
    } else {
      gps = EstadoGps.sinPermiso;
    }
    notifyListeners();
  }

  void _reiniciarDatos() {
    ruta.clear();
    _ultima = null;
    distanciaGps = 0;
    velocidadKmh = 0;
    pasos = 0;
    _acumulado = Duration.zero;
    precisionGps = null;
  }

  void _iniciarGps({bool segundoPlano = true}) {
    gps = EstadoGps.buscando;
    try {
      _subGps = GpsServicio.flujo(segundoPlano: segundoPlano).listen(
        _alPosicion,
        onError: (Object e) {
          _subGps?.cancel();
          _subGps = null;
          if (segundoPlano) {
            // Algunos celulares no permiten el servicio en primer plano:
            // se reintenta solo con la app abierta.
            _iniciarGps(segundoPlano: false);
          } else {
            gps = EstadoGps.error;
            notifyListeners();
          }
        },
      );
    } catch (_) {
      gps = EstadoGps.error;
    }
  }

  void _alPosicion(Position p) {
    precisionGps = p.accuracy;
    gps = p.accuracy <= 20 ? EstadoGps.bueno : EstadoGps.debil;
    if (p.speed >= 0) velocidadKmh = p.speed * 3.6;

    if (estado != EstadoEntreno.activo) {
      _ultima = null; // al reanudar no se suma el tramo de la pausa
      notifyListeners();
      return;
    }
    if (p.accuracy > 35) {
      notifyListeners();
      return; // lectura muy imprecisa: no se usa para la ruta
    }

    final ultima = _ultima;
    if (ultima == null) {
      ruta.add(PuntoRuta(p.latitude, p.longitude));
      _ultima = p;
    } else {
      final d = GpsServicio.distancia(
          ultima.latitude, ultima.longitude, p.latitude, p.longitude);
      final seg = p.timestamp.difference(ultima.timestamp).inMilliseconds / 1000;
      final velocidad = seg > 0 ? d / seg : 0;
      // Filtro de ruido: ignorar saltos < 2 m o > 15 m/s (54 km/h).
      if (d >= 2 && velocidad < 15) {
        distanciaGps += d;
        ruta.add(PuntoRuta(p.latitude, p.longitude));
        _ultima = p;
      }
    }
    notifyListeners();
  }

  void _alPaso(int delta) {
    if (estado == EstadoEntreno.activo) pasos += delta;
  }

  void pausar() {
    if (estado != EstadoEntreno.activo) return;
    final desde = _desde;
    if (desde != null) _acumulado += DateTime.now().difference(desde);
    _desde = null;
    estado = EstadoEntreno.pausado;
    notifyListeners();
  }

  void reanudar() {
    if (estado != EstadoEntreno.pausado) return;
    _desde = DateTime.now();
    _ultima = null;
    estado = EstadoEntreno.activo;
    notifyListeners();
  }

  Future<void> _detenerTodo() async {
    _reloj?.cancel();
    _reloj = null;
    await _subGps?.cancel();
    _subGps = null;
    _actividad.quitarOyentePasos(_alPaso);
    gps = EstadoGps.apagado;
  }

  /// Guarda el entrenamiento en SQLite. Devuelve null si duró menos de 10 s.
  Future<ResultadoEntreno?> finalizar() async {
    if (!enCurso) return null;
    pausar();
    final duracion = tiempo.inSeconds;
    final entreno = Entrenamiento(
      usuario: _actividad.usuario,
      inicio: _inicio ?? DateTime.now(),
      duracionSeg: duracion,
      distanciaM: distancia,
      pasos: pasos,
      calorias: calorias,
      velocidadKmh: velocidadPromedio,
      ruta: List.of(ruta),
    );
    await _detenerTodo();
    estado = EstadoEntreno.inactivo;
    notifyListeners();

    if (duracion < 10) return null;

    final id = await BaseDatos.instancia.guardarEntrenamiento(entreno);
    final logros = await LogrosServicio.revisar(
        _actividad.usuario, _actividad.meta, _actividad.pasosHoy);
    await _actividad.recargarSemana();
    return ResultadoEntreno(
      Entrenamiento(
        id: id,
        usuario: entreno.usuario,
        inicio: entreno.inicio,
        duracionSeg: entreno.duracionSeg,
        distanciaM: entreno.distanciaM,
        pasos: entreno.pasos,
        calorias: entreno.calorias,
        velocidadKmh: entreno.velocidadKmh,
        ruta: entreno.ruta,
      ),
      logros,
    );
  }

  /// Descarta el entrenamiento sin guardarlo (por ejemplo al cerrar sesión).
  Future<void> cancelar() async {
    await _detenerTodo();
    _reiniciarDatos();
    estado = EstadoEntreno.inactivo;
    notifyListeners();
  }
}
