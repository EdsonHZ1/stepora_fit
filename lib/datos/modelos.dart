import 'dart:convert';

/// Datos físicos del usuario (pantalla Perfil).
class Perfil {
  final double peso; // kg
  final double altura; // cm
  final int edad;
  final String sexo; // 'Hombre' | 'Mujer'

  const Perfil({
    required this.peso,
    required this.altura,
    required this.edad,
    required this.sexo,
  });

  static const vacio = Perfil(peso: 0, altura: 0, edad: 0, sexo: '');

  bool get completo => peso > 0 && altura > 0;

  /// Largo de paso estimado: 41.5 % de la altura (hombres) / 41.3 % (mujeres).
  double get zancadaMetros {
    if (altura <= 0) return 0.7;
    return altura * (sexo == 'Mujer' ? 0.413 : 0.415) / 100;
  }

  /// Calorías por distancia: peso × km × factor (más alto si corre).
  double calorias(double metros, {double velocidadKmh = 5}) {
    if (peso <= 0) return 0;
    final factor = velocidadKmh >= 8 ? 1.0 : 0.75;
    return peso * (metros / 1000) * factor;
  }

  Map<String, dynamic> aMapa() =>
      {'peso': peso, 'altura': altura, 'edad': edad, 'sexo': sexo};

  factory Perfil.deMapa(Map<String, dynamic> m) => Perfil(
        peso: (m['peso'] as num?)?.toDouble() ?? 0,
        altura: (m['altura'] as num?)?.toDouble() ?? 0,
        edad: (m['edad'] as num?)?.toInt() ?? 0,
        sexo: (m['sexo'] as String?) ?? '',
      );
}

/// Un punto de la ruta GPS.
class PuntoRuta {
  final double lat;
  final double lng;

  const PuntoRuta(this.lat, this.lng);

  List<double> aLista() => [lat, lng];
}

/// Un entrenamiento guardado en SQLite (historial, RF-06).
class Entrenamiento {
  final int? id;
  final String usuario;
  final DateTime inicio;
  final int duracionSeg;
  final double distanciaM;
  final int pasos;
  final double calorias;
  final double velocidadKmh; // promedio
  final List<PuntoRuta> ruta;

  const Entrenamiento({
    this.id,
    required this.usuario,
    required this.inicio,
    required this.duracionSeg,
    required this.distanciaM,
    required this.pasos,
    required this.calorias,
    required this.velocidadKmh,
    required this.ruta,
  });

  Map<String, Object?> aFila() => {
        'usuario': usuario,
        'inicio': inicio.millisecondsSinceEpoch,
        'duracion': duracionSeg,
        'distancia': distanciaM,
        'pasos': pasos,
        'calorias': calorias,
        'velocidad': velocidadKmh,
        'ruta': jsonEncode(ruta.map((p) => p.aLista()).toList()),
      };

  factory Entrenamiento.deFila(Map<String, Object?> f) {
    final lista = jsonDecode((f['ruta'] as String?) ?? '[]') as List;
    return Entrenamiento(
      id: f['id'] as int?,
      usuario: f['usuario'] as String,
      inicio: DateTime.fromMillisecondsSinceEpoch(f['inicio'] as int),
      duracionSeg: f['duracion'] as int,
      distanciaM: (f['distancia'] as num).toDouble(),
      pasos: f['pasos'] as int,
      calorias: (f['calorias'] as num).toDouble(),
      velocidadKmh: (f['velocidad'] as num).toDouble(),
      ruta: lista
          .map((p) => PuntoRuta(
                ((p as List)[0] as num).toDouble(),
                (p[1] as num).toDouble(),
              ))
          .toList(),
    );
  }
}

/// Pasos y tiempo activo de un día.
class DiaActividad {
  final String fecha; // 2026-12-03
  final int pasos;
  final int activoSeg;

  const DiaActividad(this.fecha, this.pasos, this.activoSeg);
}

/// Definición de un logro (insignia).
class Logro {
  final String id;
  final String titulo;
  final String descripcion;
  final String emoji;

  const Logro(this.id, this.titulo, this.descripcion, this.emoji);
}

/// Estadísticas que se usan para revisar los logros.
class Estadisticas {
  final int maxPasosDia;
  final int diasMetaCumplida;
  final int racha;
  final int entrenamientos;
  final double kmTotales;
  final double kmMaxSesion;

  const Estadisticas({
    required this.maxPasosDia,
    required this.diasMetaCumplida,
    required this.racha,
    required this.entrenamientos,
    required this.kmTotales,
    required this.kmMaxSesion,
  });
}
