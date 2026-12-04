import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/formato.dart';
import '../datos/base_datos.dart';
import '../datos/modelos.dart';
import '../datos/repo_usuarios.dart';
import '../servicios/logros_servicio.dart';

enum EstadoSensor { esperando, activo, noDisponible, sinPermiso, pausado }

enum Intensidad { reposo, ligera, moderada, intensa }

extension IntensidadTexto on Intensidad {
  String get texto => switch (this) {
        Intensidad.reposo => 'Reposo',
        Intensidad.ligera => 'Ligera',
        Intensidad.moderada => 'Moderada',
        Intensidad.intensa => 'Intensa',
      };
}

/// Controlador de la actividad diaria: podómetro, acelerómetro y giroscopio.
///
/// - RF-02 Podómetro: pasos acumulados del día.
/// - RF-03 Acelerómetro: intensidad, estado activo/inactivo y ritmo de zancada.
/// - RF-04 Giroscopio: velocidad angular, inclinación y giros.
/// - RNF-01: los listeners se cancelan al pausar o cerrar la app.
/// - RNF-03: la interfaz se refresca como máximo cada 100 ms.
/// - RNF-04: si falta un sensor se marca "No disponible" sin cerrar la app.
class ActividadControlador extends ChangeNotifier {
  ActividadControlador._();
  static final ActividadControlador instancia = ActividadControlador._();

  static const _intervalo = SensorInterval.uiInterval; // ~15 lecturas/seg
  static const historial = 80; // muestras para la gráfica

  // ---------------- Usuario ----------------
  String _usuario = '';
  Perfil perfil = Perfil.vacio;
  int meta = 10000;
  int racha = 0;

  // ---------------- Día actual ----------------
  String _fechaHoy = Formato.claveDia(DateTime.now());
  int pasosHoy = 0;
  int activoSegHoy = 0;
  Map<String, DiaActividad> semana = {};

  double get metrosHoy => pasosHoy * perfil.zancadaMetros;
  double get caloriasHoy => perfil.calorias(metrosHoy);
  double get progresoMeta => meta <= 0 ? 0.0 : (pasosHoy / meta).clamp(0.0, 1.0).toDouble();

  // ---------------- Estado de sensores ----------------
  EstadoSensor podometro = EstadoSensor.esperando;
  EstadoSensor acelerometro = EstadoSensor.esperando;
  EstadoSensor giroscopio = EstadoSensor.esperando;
  String estadoPeaton = 'desconocido'; // walking | stopped

  // Acelerómetro
  double ax = 0, ay = 0, az = 0;
  double magnitud = 0;
  double _dinamica = 0;
  Intensidad intensidad = Intensidad.reposo;
  bool get activo => intensidad != Intensidad.reposo;
  int cadencia = 0; // pasos por minuto estimados con el acelerómetro
  final List<double> hx = [], hy = [], hz = [];
  final List<DateTime> _picos = [];
  bool _sobreUmbral = false;

  // Postura (calculada con la gravedad del acelerómetro)
  double inclinacion = 0; // grados adelante(+)/atrás(-)
  double lateral = 0; // grados derecha(+)/izquierda(-)
  String orientacion = 'Vertical';

  // Giroscopio
  double gx = 0, gy = 0, gz = 0;
  String ultimoGiro = 'Ninguno';
  DateTime? _horaGiro;
  int _usuariosGiro = 0;

  // ---------------- Suscripciones ----------------
  StreamSubscription<StepCount>? _subPasos;
  StreamSubscription<PedestrianStatus>? _subPeaton;
  StreamSubscription<AccelerometerEvent>? _subAcel;
  StreamSubscription<GyroscopeEvent>? _subGiro;
  Timer? _tick;
  Timer? _vigilante;
  bool _sucio = false;
  bool _corriendo = false;
  int? _ultimoSensor;
  String? _fechaGuardada;
  int? _valorGuardado;
  int _pasosSinGuardar = 0;
  int _msActivo = 0;
  DateTime _ultimoTick = DateTime.now();
  DateTime _ultimoGuardado = DateTime.now();

  /// Otros controladores (entrenamiento) reciben cada nuevo paso.
  final List<void Function(int delta)> _oyentesPasos = [];
  void agregarOyentePasos(void Function(int) f) => _oyentesPasos.add(f);
  void quitarOyentePasos(void Function(int) f) => _oyentesPasos.remove(f);

  /// Logros desbloqueados que la interfaz aún no ha mostrado.
  final List<Logro> logrosPendientes = [];

  // =========================================================
  // Ciclo de vida
  // =========================================================

  Future<void> iniciar(String usuario) async {
    _usuario = usuario;
    perfil = await RepoUsuarios.perfil(usuario);
    meta = await RepoUsuarios.meta(usuario);
    _fechaHoy = Formato.claveDia(DateTime.now());
    final hoy = await BaseDatos.instancia.dia(usuario, _fechaHoy);
    pasosHoy = hoy?.pasos ?? 0;
    activoSegHoy = hoy?.activoSeg ?? 0;
    final (fecha, valor) = await RepoUsuarios.lecturaSensor();
    _fechaGuardada = fecha;
    _valorGuardado = valor;
    await recargarSemana();
    await reanudarSensores();
  }

  Future<void> recargarSemana() async {
    if (_usuario.isEmpty) return;
    semana = await BaseDatos.instancia.ultimosDias(_usuario, 7);
    final dias = await BaseDatos.instancia.todosLosDias(_usuario);
    racha = LogrosServicio.calcularRacha(dias, meta, pasosHoy);
    notifyListeners();
  }

  /// Se llama al volver a la app (AppLifecycleState.resumed).
  Future<void> reanudarSensores() async {
    if (_usuario.isEmpty || _corriendo) return;
    _corriendo = true;
    _ultimoTick = DateTime.now();
    await _iniciarPodometro();
    _iniciarAcelerometro();
    if (_usuariosGiro > 0) _iniciarGiroscopio();
    _tick ??= Timer.periodic(const Duration(milliseconds: 100), (_) => _alTick());
    notifyListeners();
  }

  /// Se llama al minimizar la app (AppLifecycleState.paused) – RNF-01.
  /// Si hay un entrenamiento activo se mantiene solo el podómetro.
  Future<void> pausarSensores({bool mantenerPodometro = false}) async {
    if (!_corriendo) return;
    _corriendo = false;
    await _subAcel?.cancel();
    _subAcel = null;
    await _subGiro?.cancel();
    _subGiro = null;
    _tick?.cancel();
    _tick = null;
    _vigilante?.cancel();
    _vigilante = null;
    if (!mantenerPodometro) {
      await _subPasos?.cancel();
      _subPasos = null;
      await _subPeaton?.cancel();
      _subPeaton = null;
      if (podometro == EstadoSensor.activo) podometro = EstadoSensor.pausado;
    }
    await _guardar();
    if (!mantenerPodometro) {
      _fechaGuardada = _fechaHoy;
      _valorGuardado = _ultimoSensor ?? _valorGuardado;
      _ultimoSensor = null;
    }
    if (acelerometro == EstadoSensor.activo) {
      acelerometro = EstadoSensor.pausado;
    }
    if (giroscopio == EstadoSensor.activo) giroscopio = EstadoSensor.pausado;
  }

  /// Al cerrar sesión: se cancela todo.
  Future<void> detener() async {
    await pausarSensores();
    await _subPasos?.cancel();
    _subPasos = null;
    await _subPeaton?.cancel();
    _subPeaton = null;
    _usuario = '';
    _ultimoSensor = null;
    _usuariosGiro = 0;
    podometro = acelerometro = giroscopio = EstadoSensor.esperando;
  }

  // =========================================================
  // Podómetro
  // =========================================================

  Future<void> _iniciarPodometro() async {
    if (_subPasos != null) return;
    try {
      final permiso = await Permission.activityRecognition.status;
      if (!permiso.isGranted) {
        podometro = EstadoSensor.sinPermiso;
        return;
      }
    } catch (_) {
      // Android < 10 no necesita este permiso.
    }
    podometro = EstadoSensor.esperando;
    try {
      _subPasos = Pedometer.stepCountStream.listen(
        (e) => _alPaso(e.steps),
        onError: (Object _) {
          podometro = EstadoSensor.noDisponible;
          _subPasos?.cancel();
          _subPasos = null;
          _sucio = true;
        },
        cancelOnError: true,
      );
      _subPeaton = Pedometer.pedestrianStatusStream.listen(
        (e) {
          estadoPeaton = e.status;
          _sucio = true;
        },
        onError: (Object _) => estadoPeaton = 'desconocido',
        cancelOnError: true,
      );
    } catch (_) {
      podometro = EstadoSensor.noDisponible;
    }
  }

  /// Vuelve a intentar el podómetro después de conceder el permiso.
  Future<void> reintentarPodometro() async {
    await _subPasos?.cancel();
    _subPasos = null;
    await _subPeaton?.cancel();
    _subPeaton = null;
    await _iniciarPodometro();
    notifyListeners();
  }

  void _alPaso(int lectura) {
    podometro = EstadoSensor.activo;
    _revisarCambioDeDia();
    var delta = 0;
    final anterior = _ultimoSensor;
    if (anterior == null) {
      // Primera lectura de esta sesión: comparamos con la guardada en el celular.
      if (_fechaGuardada == _fechaHoy && _valorGuardado != null) {
        final valor = _valorGuardado!;
        delta = lectura >= valor ? lectura - valor : lectura; // se reinició el cel
        if (delta > 60000) delta = 0; // lectura inválida
      }
    } else {
      delta = lectura - anterior;
      if (delta < 0) delta = lectura; // se reinició el celular
    }
    _ultimoSensor = lectura;

    if (delta > 0) {
      pasosHoy += delta;
      _pasosSinGuardar += delta;
      for (final f in List.of(_oyentesPasos)) {
        f(delta);
      }
      if (_pasosSinGuardar >= 25) _guardar();
    } else if (anterior == null) {
      RepoUsuarios.guardarLecturaSensor(_fechaHoy, lectura);
    }
    _sucio = true;
  }

  // =========================================================
  // Acelerómetro (RF-03)
  // =========================================================

  void _iniciarAcelerometro() {
    if (_subAcel != null) return;
    acelerometro = EstadoSensor.esperando;
    try {
      _subAcel = accelerometerEventStream(samplingPeriod: _intervalo).listen(
        _alAcelerometro,
        onError: (Object _) {
          acelerometro = EstadoSensor.noDisponible;
          _sucio = true;
        },
        cancelOnError: true,
      );
    } catch (_) {
      acelerometro = EstadoSensor.noDisponible;
    }
    // Si en 3 s no llega ningún dato, el sensor no existe (fallback).
    _vigilante?.cancel();
    _vigilante = Timer(const Duration(seconds: 3), () {
      if (acelerometro == EstadoSensor.esperando) {
        acelerometro = EstadoSensor.noDisponible;
      }
      if (giroscopio == EstadoSensor.esperando && _usuariosGiro > 0) {
        giroscopio = EstadoSensor.noDisponible;
      }
      _sucio = true;
    });
  }

  void _alAcelerometro(AccelerometerEvent e) {
    acelerometro = EstadoSensor.activo;
    ax = e.x;
    ay = e.y;
    az = e.z;
    magnitud = math.sqrt(ax * ax + ay * ay + az * az);

    // Aceleración dinámica (sin la gravedad), suavizada.
    final dinamica = (magnitud - 9.81).abs();
    _dinamica = _dinamica * 0.8 + dinamica * 0.2;
    intensidad = _dinamica < 0.35
        ? Intensidad.reposo
        : _dinamica < 1.5
            ? Intensidad.ligera
            : _dinamica < 4
                ? Intensidad.moderada
                : Intensidad.intensa;

    // Detección de zancadas: cada pico sobre el umbral es un paso.
    final ahora = DateTime.now();
    if (dinamica > 1.8 && !_sobreUmbral) {
      _sobreUmbral = true;
      if (_picos.isEmpty ||
          ahora.difference(_picos.last).inMilliseconds > 250) {
        _picos.add(ahora);
      }
    } else if (dinamica < 1.0) {
      _sobreUmbral = false;
    }
    _picos.removeWhere((t) => ahora.difference(t).inSeconds >= 10);
    cadencia = activo ? _picos.length * 6 : 0;

    // Postura (con la gravedad)
    inclinacion = math.atan2(az, math.sqrt(ay * ay + ax * ax)) * 180 / math.pi;
    lateral = math.atan2(-ax, ay.abs() + 0.0001) * 180 / math.pi;
    if (az.abs() > 7.5) {
      orientacion = az > 0 ? 'Horizontal (boca arriba)' : 'Horizontal (boca abajo)';
    } else if (ay.abs() >= ax.abs()) {
      orientacion = ay >= 0 ? 'Vertical' : 'Vertical (invertido)';
    } else {
      orientacion = 'Horizontal (de lado)';
    }

    _agregar(hx, ax);
    _agregar(hy, ay);
    _agregar(hz, az);
    _sucio = true;
  }

  void _agregar(List<double> l, double v) {
    l.add(v);
    if (l.length > historial) l.removeAt(0);
  }

  // =========================================================
  // Giroscopio (RF-04) – solo mientras la pestaña Sensores está abierta
  // =========================================================

  void usarGiroscopio() {
    _usuariosGiro++;
    if (_corriendo) _iniciarGiroscopio();
  }

  void soltarGiroscopio() {
    _usuariosGiro = math.max(0, _usuariosGiro - 1);
    if (_usuariosGiro == 0) {
      _subGiro?.cancel();
      _subGiro = null;
      if (giroscopio == EstadoSensor.activo) giroscopio = EstadoSensor.pausado;
    }
  }

  void _iniciarGiroscopio() {
    if (_subGiro != null) return;
    if (giroscopio != EstadoSensor.noDisponible) {
      giroscopio = EstadoSensor.esperando;
    }
    try {
      _subGiro = gyroscopeEventStream(samplingPeriod: _intervalo).listen(
        _alGiroscopio,
        onError: (Object _) {
          giroscopio = EstadoSensor.noDisponible;
          _sucio = true;
        },
        cancelOnError: true,
      );
    } catch (_) {
      giroscopio = EstadoSensor.noDisponible;
    }
    Timer(const Duration(seconds: 3), () {
      if (giroscopio == EstadoSensor.esperando) {
        giroscopio = EstadoSensor.noDisponible;
        _sucio = true;
      }
    });
  }

  void _alGiroscopio(GyroscopeEvent e) {
    giroscopio = EstadoSensor.activo;
    gx = e.x;
    gy = e.y;
    gz = e.z;
    // Giro del cuerpo: rotación fuerte sobre el eje vertical del celular.
    final ahora = DateTime.now();
    final eje = gy.abs() > gz.abs() ? gy : gz;
    if (eje.abs() > 1.5 &&
        (_horaGiro == null || ahora.difference(_horaGiro!).inMilliseconds > 800)) {
      _horaGiro = ahora;
      ultimoGiro = eje > 0 ? 'Vuelta a la izquierda' : 'Vuelta a la derecha';
    } else if (gx.abs() > 1.5 &&
        (_horaGiro == null || ahora.difference(_horaGiro!).inMilliseconds > 800)) {
      _horaGiro = ahora;
      ultimoGiro = gx > 0 ? 'Inclinación hacia atrás' : 'Inclinación hacia adelante';
    }
    _sucio = true;
  }

  // =========================================================
  // Refresco, tiempo activo y guardado
  // =========================================================

  void _alTick() {
    final ahora = DateTime.now();
    final ms = ahora.difference(_ultimoTick).inMilliseconds;
    _ultimoTick = ahora;
    if (activo && ms < 1000) {
      _msActivo += ms;
      if (_msActivo >= 1000) {
        activoSegHoy += _msActivo ~/ 1000;
        _msActivo %= 1000;
      }
    }
    if (ahora.difference(_ultimoGuardado).inSeconds >= 30) _guardar();
    if (_sucio) {
      _sucio = false;
      notifyListeners();
    }
  }

  void _revisarCambioDeDia() {
    final hoy = Formato.claveDia(DateTime.now());
    if (hoy != _fechaHoy) {
      if (_usuario.isNotEmpty) {
        BaseDatos.instancia.guardarDia(_usuario, _fechaHoy, pasosHoy, activoSegHoy);
      }
      _fechaHoy = hoy;
      pasosHoy = 0;
      activoSegHoy = 0;
      recargarSemana();
    }
  }

  Future<void> _guardar() async {
    _ultimoGuardado = DateTime.now();
    if (_usuario.isEmpty) return;
    _revisarCambioDeDia();
    _pasosSinGuardar = 0;
    try {
      await BaseDatos.instancia
          .guardarDia(_usuario, _fechaHoy, pasosHoy, activoSegHoy);
      final lectura = _ultimoSensor;
      if (lectura != null) {
        await RepoUsuarios.guardarLecturaSensor(_fechaHoy, lectura);
      }
      semana[_fechaHoy] = DiaActividad(_fechaHoy, pasosHoy, activoSegHoy);
      final nuevos = await LogrosServicio.revisar(_usuario, meta, pasosHoy);
      if (nuevos.isNotEmpty) {
        logrosPendientes.addAll(nuevos);
        final dias = await BaseDatos.instancia.todosLosDias(_usuario);
        racha = LogrosServicio.calcularRacha(dias, meta, pasosHoy);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('No se pudo guardar la actividad: $e');
    }
  }

  // =========================================================
  // Perfil y meta
  // =========================================================

  Future<void> actualizarPerfil(Perfil nuevo) async {
    perfil = nuevo;
    await RepoUsuarios.guardarPerfil(_usuario, nuevo);
    notifyListeners();
  }

  Future<void> actualizarMeta(int nueva) async {
    meta = nueva;
    await RepoUsuarios.guardarMeta(_usuario, nueva);
    await _guardar();
    await recargarSemana();
  }

  String get usuario => _usuario;
}
