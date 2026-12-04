import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum EstadoBiometria {
  /// El celular tiene sensor y hay al menos una huella registrada.
  lista,

  /// Tiene sensor pero el usuario no ha registrado ninguna huella.
  sinHuellaRegistrada,

  /// El celular no tiene sensor de huella (fallback, RNF-04).
  sinSensor,
}

enum ResultadoBiometria { exito, fallo, cancelado, bloqueado, error }

/// Envuelve local_auth 3.x (BiometricPrompt de Android) — RF-01.
class BiometriaServicio {
  static final _auth = LocalAuthentication();

  static Future<EstadoBiometria> estado() async {
    try {
      final soportado = await _auth.isDeviceSupported();
      final puede = await _auth.canCheckBiometrics;
      if (!soportado && !puede) return EstadoBiometria.sinSensor;
      final registradas = await _auth.getAvailableBiometrics();
      if (registradas.isEmpty) return EstadoBiometria.sinHuellaRegistrada;
      return EstadoBiometria.lista;
    } on LocalAuthException {
      return EstadoBiometria.sinSensor;
    } on PlatformException {
      return EstadoBiometria.sinSensor;
    } on MissingPluginException {
      return EstadoBiometria.sinSensor;
    }
  }

  static Future<ResultadoBiometria> autenticar() async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Coloca tu huella para entrar a Stepora Fit',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return ok ? ResultadoBiometria.exito : ResultadoBiometria.fallo;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.temporaryLockout ||
          e.code == LocalAuthExceptionCode.biometricLockout) {
        return ResultadoBiometria.bloqueado;
      }
      final codigo = e.code.toString().toLowerCase();
      if (codigo.contains('cancel')) return ResultadoBiometria.cancelado;
      if (codigo.contains('nobiometric') || codigo.contains('notenrolled')) {
        return ResultadoBiometria.error;
      }
      return ResultadoBiometria.fallo;
    } on PlatformException catch (e) {
      final codigo = e.code.toLowerCase();
      if (codigo.contains('lockedout')) return ResultadoBiometria.bloqueado;
      if (codigo.contains('cancel')) return ResultadoBiometria.cancelado;
      return ResultadoBiometria.error;
    }
  }
}
