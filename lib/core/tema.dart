import 'package:flutter/material.dart';

/// Colores tomados del logo de Stepora Fit.
class Colores {
  static const Color azul = Color(0xFF1E3A8A);
  static const Color azulClaro = Color(0xFF1E88E5);
  static const Color verde = Color(0xFF22C0A0);
  static const Color naranja = Color(0xFFE8602C);
  static const Color rojo = Color(0xFFDC2626);
  static const Color ambar = Color(0xFFF59E0B);
  static const Color texto = Color(0xFF1F2937);
  static const Color gris = Color(0xFF6B7280);

  // Modo oscuro
  static const Color fondoOscuro = Color(0xFF0B1220);
  static const Color fondoOscuro2 = Color(0xFF13203A);
  static const Color tarjetaOscura = Color(0xF0182235);
  static const Color azulOscuroTexto = Color(0xFF8FB4FF);
}

/// Helpers para que cada widget tome el color correcto en claro y oscuro.
extension ColoresContexto on BuildContext {
  bool get oscuro => Theme.of(this).brightness == Brightness.dark;

  /// Color de títulos (azul del logo en claro, azul suave en oscuro).
  Color get titulo => oscuro ? Colores.azulOscuroTexto : Colores.azul;

  /// Texto secundario.
  Color get secundario =>
      oscuro ? const Color(0xFF9AA4B2) : Colores.gris;

  /// Fondo de las tarjetas.
  Color get tarjeta =>
      oscuro ? Colores.tarjetaOscura : const Color(0xEBFFFFFF);

  /// Fondo de pista de barras y separadores.
  Color get pista => oscuro ? const Color(0xFF263247) : const Color(0xFFE5ECF6);
}

class TemaApp {
  static InputDecorationTheme _inputs(bool oscuro) {
    final borde = oscuro ? const Color(0xFF334155) : const Color(0xFFD0D7E2);
    OutlineInputBorder b(Color c, [double w = 1.5]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return InputDecorationTheme(
      filled: true,
      fillColor: oscuro ? const Color(0xFF0F172A) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: b(borde),
      enabledBorder: b(borde),
      focusedBorder: b(Colores.azulClaro, 2),
    );
  }

  static ThemeData _base(Brightness brillo) {
    final oscuro = brillo == Brightness.dark;
    final esquema = ColorScheme.fromSeed(
      seedColor: Colores.azul,
      brightness: brillo,
      primary: oscuro ? Colores.azulClaro : Colores.azul,
      secondary: Colores.verde,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brillo,
      colorScheme: esquema,
      scaffoldBackgroundColor:
          oscuro ? Colores.fondoOscuro : const Color(0xFFF3F7FC),
      inputDecorationTheme: _inputs(oscuro),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: oscuro ? Colores.azulClaro : Colores.azul,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: oscuro ? Colores.azulOscuroTexto : Colores.azul,
          minimumSize: const Size.fromHeight(50),
          side: BorderSide(
              color: oscuro ? Colores.azulOscuroTexto : Colores.azul,
              width: 1.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: oscuro ? const Color(0xFF111A2B) : Colors.white,
        indicatorColor:
            oscuro ? const Color(0xFF1E3A8A) : const Color(0xFFDCE8FB),
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }

  static ThemeData get claro => _base(Brightness.light);
  static ThemeData get oscuro => _base(Brightness.dark);
}
