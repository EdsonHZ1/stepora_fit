import 'package:flutter/material.dart';

import '../datos/repo_usuarios.dart';

/// Usuario que tiene la sesión abierta.
class Sesion {
  static String correo = '';
  static String nombre = '';

  static String get primerNombre {
    final n = nombre.trim();
    if (n.isEmpty) return '';
    return n.split(' ').first;
  }

  static String get inicial =>
      nombre.trim().isEmpty ? '?' : nombre.trim()[0].toUpperCase();

  static Future<void> abrir(String correoUsuario) async {
    correo = RepoUsuarios.limpiar(correoUsuario);
    nombre = await RepoUsuarios.nombre(correo);
    await RepoUsuarios.guardarUltimo(correo);
  }

  static void cerrar() {
    correo = '';
    nombre = '';
  }
}

/// Modo claro / oscuro / automático, guardado en el celular.
class TemaControlador extends ValueNotifier<ThemeMode> {
  TemaControlador._() : super(ThemeMode.system);
  static final TemaControlador instancia = TemaControlador._();

  Future<void> cargar() async => value = await RepoUsuarios.tema();

  Future<void> cambiar(ThemeMode modo) async {
    value = modo;
    await RepoUsuarios.guardarTema(modo);
  }
}
