import '../core/formato.dart';
import '../datos/base_datos.dart';
import '../datos/modelos.dart';

/// Metas, racha y logros (insignias) guardados en SQLite.
class LogrosServicio {
  static const lista = <Logro>[
    Logro('pasos_1k', 'Primeros pasos', '1,000 pasos en un día', '👟'),
    Logro('meta', 'Meta cumplida', 'Cumple tu meta diaria', '🎯'),
    Logro('pasos_10k', 'Diez mil', '10,000 pasos en un día', '🏃'),
    Logro('entreno_1', 'Arranque', 'Termina tu primer entrenamiento', '🚀'),
    Logro('km_5', 'Primeros 5 km', '5 km recorridos en total', '🥉'),
    Logro('sesion_5k', 'Carrera de 5K', '5 km en un solo entrenamiento', '🥈'),
    Logro('km_42', 'Maratonista', '42 km recorridos en total', '🥇'),
    Logro('racha_3', 'En racha', '3 días seguidos con la meta', '🔥'),
    Logro('racha_7', 'Imparable', '7 días seguidos con la meta', '⚡'),
    Logro('entreno_10', 'Constante', '10 entrenamientos terminados', '🏅'),
  ];

  static bool _cumple(String id, Estadisticas e) {
    switch (id) {
      case 'pasos_1k':
        return e.maxPasosDia >= 1000;
      case 'meta':
        return e.diasMetaCumplida >= 1;
      case 'pasos_10k':
        return e.maxPasosDia >= 10000;
      case 'entreno_1':
        return e.entrenamientos >= 1;
      case 'km_5':
        return e.kmTotales >= 5;
      case 'sesion_5k':
        return e.kmMaxSesion >= 5;
      case 'km_42':
        return e.kmTotales >= 42;
      case 'racha_3':
        return e.racha >= 3;
      case 'racha_7':
        return e.racha >= 7;
      case 'entreno_10':
        return e.entrenamientos >= 10;
    }
    return false;
  }

  /// Días seguidos (hasta hoy, o hasta ayer si hoy aún no se cumple) con la meta.
  static int calcularRacha(List<DiaActividad> dias, int meta, int pasosHoy) {
    final cumplidos = <String>{
      for (final d in dias)
        if (d.pasos >= meta) d.fecha,
    };
    final hoy = Formato.soloDia(DateTime.now());
    final claveHoy = Formato.claveDia(hoy);
    if (pasosHoy >= meta) cumplidos.add(claveHoy);

    var dia = cumplidos.contains(claveHoy)
        ? hoy
        : hoy.subtract(const Duration(days: 1));
    var racha = 0;
    while (cumplidos.contains(Formato.claveDia(dia))) {
      racha++;
      dia = dia.subtract(const Duration(days: 1));
    }
    return racha;
  }

  static Future<Estadisticas> estadisticas(
      String usuario, int meta, int pasosHoy) async {
    final bd = BaseDatos.instancia;
    final dias = await bd.todosLosDias(usuario);
    final entrenos = await bd.entrenamientos(usuario);

    var maxDia = pasosHoy;
    var metaDias = pasosHoy >= meta ? 1 : 0;
    final hoy = Formato.claveDia(DateTime.now());
    for (final d in dias) {
      if (d.pasos > maxDia) maxDia = d.pasos;
      if (d.fecha != hoy && d.pasos >= meta) metaDias++;
    }
    var km = 0.0;
    var kmMax = 0.0;
    for (final e in entrenos) {
      final k = e.distanciaM / 1000;
      km += k;
      if (k > kmMax) kmMax = k;
    }
    return Estadisticas(
      maxPasosDia: maxDia,
      diasMetaCumplida: metaDias,
      racha: calcularRacha(dias, meta, pasosHoy),
      entrenamientos: entrenos.length,
      kmTotales: km,
      kmMaxSesion: kmMax,
    );
  }

  /// Revisa y guarda logros nuevos. Devuelve los recién desbloqueados.
  static Future<List<Logro>> revisar(
      String usuario, int meta, int pasosHoy) async {
    try {
      final bd = BaseDatos.instancia;
      final ya = await bd.logros(usuario);
      final e = await estadisticas(usuario, meta, pasosHoy);
      final nuevos = <Logro>[];
      for (final l in lista) {
        if (!ya.containsKey(l.id) && _cumple(l.id, e)) {
          await bd.desbloquearLogro(usuario, l.id);
          nuevos.add(l);
        }
      }
      return nuevos;
    } catch (_) {
      return const [];
    }
  }
}
