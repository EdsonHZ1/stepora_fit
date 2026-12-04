/// Funciones de formato (sin dependencias externas).
class Formato {
  static const _dias = [
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'
  ];
  static const _diasCortos = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  static const _meses = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic'
  ];

  static String _dos(int n) => n.toString().padLeft(2, '0');

  /// Clave de día para la base de datos: 2026-12-03
  static String claveDia(DateTime f) =>
      '${f.year}-${_dos(f.month)}-${_dos(f.day)}';

  static DateTime soloDia(DateTime f) => DateTime(f.year, f.month, f.day);

  /// "Jueves 3 dic"
  static String fechaLarga(DateTime f) =>
      '${_dias[f.weekday - 1]} ${f.day} ${_meses[f.month - 1]}';

  static String diaCorto(DateTime f) => _diasCortos[f.weekday - 1];

  static String mes(DateTime f) => _meses[f.month - 1];

  /// "Hoy · 07:12", "Ayer · 18:40" o "Lun 1 dic · 06:55"
  static String fechaSesion(DateTime f) {
    final hoy = soloDia(DateTime.now());
    final dia = soloDia(f);
    final hora = '${_dos(f.hour)}:${_dos(f.minute)}';
    if (dia == hoy) return 'Hoy · $hora';
    if (dia == hoy.subtract(const Duration(days: 1))) return 'Ayer · $hora';
    final nombre = _dias[f.weekday - 1].substring(0, 3);
    return '$nombre ${f.day} ${_meses[f.month - 1]} · $hora';
  }

  /// 00:24:18
  static String cronometro(Duration d) =>
      '${_dos(d.inHours)}:${_dos(d.inMinutes % 60)}:${_dos(d.inSeconds % 60)}';

  /// "24 min" o "1h 05m"
  static String duracionCorta(int segundos) {
    final h = segundos ~/ 3600;
    final m = (segundos % 3600) ~/ 60;
    if (h > 0) return '${h}h ${_dos(m)}m';
    if (m > 0) return '$m min';
    return '$segundos s';
  }

  /// 6842 -> "6,842"
  static String miles(num n) {
    final s = n.round().abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return n < 0 ? '-$b' : b.toString();
  }

  /// 850 -> "850 m", 3210 -> "3.21 km"
  static String distancia(double metros) => metros < 1000
      ? '${metros.toStringAsFixed(0)} m'
      : '${(metros / 1000).toStringAsFixed(2)} km';

  /// Ritmo en min/km a partir de segundos y metros: "7:30"
  static String ritmo(int segundos, double metros) {
    if (metros < 50 || segundos <= 0) return '--:--';
    final segPorKm = segundos / (metros / 1000);
    if (segPorKm > 60 * 60) return '--:--';
    final m = segPorKm ~/ 60;
    final s = (segPorKm % 60).round();
    return '$m:${_dos(s == 60 ? 0 : s)}';
  }
}
