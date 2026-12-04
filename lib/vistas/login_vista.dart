import 'package:flutter/material.dart';

import '../controladores/sesion.dart';
import '../core/tema.dart';
import '../datos/repo_usuarios.dart';
import '../servicios/biometria_servicio.dart';
import '../widgets/comunes.dart';
import 'permisos_vista.dart';
import 'principal_vista.dart';
import 'registro_vista.dart';

/// Inicio de sesión (antes Screen1 de App Inventor).
///
/// RF-01: después de la contraseña la huella es OBLIGATORIA. Solo se entra
/// tras validarla, con alertas de éxito o fallo.
class LoginVista extends StatefulWidget {
  const LoginVista({super.key});

  @override
  State<LoginVista> createState() => _LoginVistaState();
}

class _LoginVistaState extends State<LoginVista> {
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _ocultar = true;
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _precargarUltimo();
  }

  Future<void> _precargarUltimo() async {
    final ultimo = await RepoUsuarios.ultimoUsuario();
    if (ultimo != null && mounted && _correo.text.isEmpty) {
      setState(() => _correo.text = ultimo);
    }
  }

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesion() async {
    FocusScope.of(context).unfocus();
    final correo = _correo.text.trim();
    final contrasena = _contrasena.text;
    if (correo.isEmpty || contrasena.isEmpty) {
      mostrarMensaje(context, 'Escribe tu correo y tu contraseña', error: true);
      return;
    }
    setState(() => _cargando = true);
    final ok = await RepoUsuarios.validar(correo, contrasena);
    if (!mounted) return;
    setState(() => _cargando = false);
    if (!ok) {
      await mostrarAlerta(
        context,
        titulo: 'Datos incorrectos',
        texto: 'Error: contraseña o usuario inválido.',
        exito: false,
      );
      return;
    }
    await _verificarHuella(correo, desdeContrasena: true);
  }

  Future<void> _entrarConHuella() async {
    final correo = await RepoUsuarios.ultimoUsuario();
    if (!mounted) return;
    if (correo == null) {
      await mostrarAlerta(
        context,
        titulo: 'Activa tu huella',
        texto:
            'La primera vez entra con tu correo y contraseña. Después podrás entrar solo con tu huella.',
        exito: true,
        icono: Icons.fingerprint,
      );
      return;
    }
    await _verificarHuella(correo, desdeContrasena: false);
  }

  /// Paso biométrico obligatorio (RF-01).
  Future<void> _verificarHuella(String correo,
      {required bool desdeContrasena}) async {
    final estado = await BiometriaServicio.estado();
    if (!mounted) return;

    switch (estado) {
      case EstadoBiometria.sinSensor:
        // Fallback (RNF-04): celular sin lector de huella.
        if (!desdeContrasena) {
          mostrarMensaje(context, 'Este celular no tiene lector de huella',
              error: true);
          return;
        }
        await mostrarAlerta(
          context,
          titulo: 'Sin lector de huella',
          texto:
              'Este celular no tiene sensor de huella, así que entrarás solo con tu contraseña.',
          icono: Icons.info_outline,
          boton: 'Entrar',
        );
        if (mounted) await _entrar(correo);
        return;

      case EstadoBiometria.sinHuellaRegistrada:
        await mostrarAlerta(
          context,
          titulo: 'Registra una huella',
          texto:
              'Tu celular tiene lector, pero no hay huellas guardadas. Agrégala en Ajustes > Seguridad y vuelve a intentarlo.',
          exito: false,
          icono: Icons.fingerprint,
        );
        return;

      case EstadoBiometria.lista:
        break;
    }

    final resultado = await BiometriaServicio.autenticar();
    if (!mounted) return;
    final nombre = await RepoUsuarios.nombre(correo);
    if (!mounted) return;

    switch (resultado) {
      case ResultadoBiometria.exito:
        await mostrarAlerta(
          context,
          titulo: 'Huella reconocida',
          texto: nombre.isEmpty
              ? 'Bienvenido de nuevo'
              : 'Bienvenido de nuevo, ${nombre.split(' ').first}',
          icono: Icons.fingerprint,
          boton: 'Continuar',
        );
        if (mounted) await _entrar(correo);
      case ResultadoBiometria.fallo:
        await mostrarAlerta(
          context,
          titulo: 'Huella no reconocida',
          texto: 'La autenticación es inválida. Acceso denegado.',
          exito: false,
          icono: Icons.fingerprint,
        );
      case ResultadoBiometria.bloqueado:
        await mostrarAlerta(
          context,
          titulo: 'Demasiados intentos',
          texto:
              'El lector se bloqueó por seguridad. Espera unos segundos e inténtalo de nuevo.',
          exito: false,
          icono: Icons.lock_clock,
        );
      case ResultadoBiometria.cancelado:
        mostrarMensaje(context, 'Verificación cancelada', error: true);
      case ResultadoBiometria.error:
        await mostrarAlerta(
          context,
          titulo: 'Error',
          texto: 'No se pudo usar el lector de huella.',
          exito: false,
        );
    }
  }

  Future<void> _entrar(String correo) async {
    await Sesion.abrir(correo);
    final vistos = await RepoUsuarios.permisosVistos(correo);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => vistos
            ? const PrincipalVista()
            : const PermisosVista(primeraVez: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PantallaCentrada(
      child: Column(
        children: [
          const Logo(alto: 150),
          const SizedBox(height: 14),
          Tarjeta(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Bienvenido',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: context.titulo)),
                Text('Inicia sesión para continuar',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.secundario)),
                const Etiqueta('Correo'),
                TextField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    hintText: 'tucorreo@ejemplo.com',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
                const Etiqueta('Contraseña'),
                TextField(
                  controller: _contrasena,
                  obscureText: _ocultar,
                  onSubmitted: (_) => _iniciarSesion(),
                  decoration: InputDecoration(
                    hintText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _ocultar ? 'Mostrar' : 'Ocultar',
                      icon: Icon(
                          _ocultar ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _ocultar = !_ocultar),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _cargando ? null : _iniciarSesion,
                  child: _cargando
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Iniciar sesión'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Expanded(child: Divider(color: context.pista)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('o',
                          style: TextStyle(color: context.secundario)),
                    ),
                    Expanded(child: Divider(color: context.pista)),
                  ]),
                ),
                OutlinedButton.icon(
                  onPressed: _cargando ? null : _entrarConHuella,
                  icon: const Icon(Icons.fingerprint, size: 28),
                  label: const Text('Entrar con huella digital'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('¿No tienes cuenta?'),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegistroVista()),
                  ),
                  child: const Text('Regístrate',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
