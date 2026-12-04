import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modelos.dart';

/// Usuarios, perfil y preferencias guardados en SharedPreferences.
/// (En App Inventor esto estaba en FirebaseDB.)
class RepoUsuarios {
  static const _kUsuarios = 'usuarios';
  static const _kUltimo = 'ultimo_usuario';
  static const _kTema = 'tema';

  static String limpiar(String correo) => correo.trim().toLowerCase();

  /// La contraseña nunca se guarda en texto plano: solo su hash SHA-256.
  static String _hash(String texto) =>
      sha256.convert(utf8.encode(texto)).toString();

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<Map<String, dynamic>> _usuarios() async {
    final texto = (await _prefs).getString(_kUsuarios);
    if (texto == null) return {};
    return Map<String, dynamic>.from(jsonDecode(texto) as Map);
  }

  // ---------------- Cuentas ----------------

  static Future<bool> existe(String correo) async =>
      (await _usuarios()).containsKey(limpiar(correo));

  static Future<void> registrar({
    required String nombre,
    required String correo,
    required String telefono,
    required String contrasena,
  }) async {
    final usuarios = await _usuarios();
    usuarios[limpiar(correo)] = {
      'nombre': nombre.trim(),
      'telefono': telefono.trim(),
      'hash': _hash(contrasena),
    };
    await (await _prefs).setString(_kUsuarios, jsonEncode(usuarios));
  }

  static Future<bool> validar(String correo, String contrasena) async {
    final datos = (await _usuarios())[limpiar(correo)];
    if (datos == null) return false;
    return datos['hash'] == _hash(contrasena);
  }

  static Future<String> nombre(String correo) async {
    final datos = (await _usuarios())[limpiar(correo)];
    return (datos?['nombre'] as String?) ?? '';
  }

  static Future<String> telefono(String correo) async {
    final datos = (await _usuarios())[limpiar(correo)];
    return (datos?['telefono'] as String?) ?? '';
  }

  // ---------------- Sesión / huella ----------------

  static Future<void> guardarUltimo(String correo) async =>
      (await _prefs).setString(_kUltimo, limpiar(correo));

  /// Último usuario que entró en este celular (la huella entra con él).
  static Future<String?> ultimoUsuario() async {
    final correo = (await _prefs).getString(_kUltimo);
    if (correo == null) return null;
    return await existe(correo) ? correo : null;
  }

  static Future<bool> permisosVistos(String correo) async =>
      (await _prefs).getBool('permisos_${limpiar(correo)}') ?? false;

  static Future<void> marcarPermisosVistos(String correo) async =>
      (await _prefs).setBool('permisos_${limpiar(correo)}', true);

  // ---------------- Perfil ----------------

  static Future<Perfil> perfil(String correo) async {
    final texto = (await _prefs).getString('perfil_${limpiar(correo)}');
    if (texto == null) return Perfil.vacio;
    return Perfil.deMapa(Map<String, dynamic>.from(jsonDecode(texto) as Map));
  }

  static Future<void> guardarPerfil(String correo, Perfil perfil) async =>
      (await _prefs)
          .setString('perfil_${limpiar(correo)}', jsonEncode(perfil.aMapa()));

  // ---------------- Meta diaria ----------------

  static Future<int> meta(String correo) async =>
      (await _prefs).getInt('meta_${limpiar(correo)}') ?? 10000;

  static Future<void> guardarMeta(String correo, int meta) async =>
      (await _prefs).setInt('meta_${limpiar(correo)}', meta);

  // ---------------- Podómetro (estado del sensor) ----------------
  // El sensor STEP_COUNTER cuenta desde que se prendió el celular,
  // así que guardamos la última lectura para calcular la diferencia.

  static Future<(String?, int?)> lecturaSensor() async {
    final prefs = await _prefs;
    return (prefs.getString('sensor_fecha'), prefs.getInt('sensor_valor'));
  }

  static Future<void> guardarLecturaSensor(String fecha, int valor) async {
    final prefs = await _prefs;
    await prefs.setString('sensor_fecha', fecha);
    await prefs.setInt('sensor_valor', valor);
  }

  // ---------------- Tema ----------------

  static Future<ThemeMode> tema() async {
    switch ((await _prefs).getString(_kTema)) {
      case 'claro':
        return ThemeMode.light;
      case 'oscuro':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static Future<void> guardarTema(ThemeMode modo) async {
    final valor = switch (modo) {
      ThemeMode.light => 'claro',
      ThemeMode.dark => 'oscuro',
      ThemeMode.system => 'sistema',
    };
    await (await _prefs).setString(_kTema, valor);
  }
}
