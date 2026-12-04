import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/tema.dart';
import '../datos/repo_usuarios.dart';
import '../widgets/comunes.dart';

/// Registro de cuenta (antes la pantalla Registrar de App Inventor).
class RegistroVista extends StatefulWidget {
  const RegistroVista({super.key});

  @override
  State<RegistroVista> createState() => _RegistroVistaState();
}

class _RegistroVistaState extends State<RegistroVista> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _telefono = TextEditingController();
  final _contrasena = TextEditingController();
  final _verificar = TextEditingController();
  bool _ocultar = true;
  bool _guardando = false;

  // Mismas reglas que la extensión Xreg de App Inventor.
  static final _regexContrasena =
      RegExp(r'^(?=.*[A-Z])(?=.*[a-z])(?=.*[0-9])(?=.*[@#$%&*]).{8,}$');
  static final _regexCorreo = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  @override
  void initState() {
    super.initState();
    _contrasena.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _telefono.dispose();
    _contrasena.dispose();
    _verificar.dispose();
    super.dispose();
  }

  Future<void> _registrar() async {
    FocusScope.of(context).unfocus();
    final nombre = _nombre.text.trim();
    final correo = _correo.text.trim();
    final telefono = _telefono.text.trim();
    final contrasena = _contrasena.text;

    String? error;
    if (nombre.isEmpty || correo.isEmpty || telefono.isEmpty || contrasena.isEmpty) {
      error = 'Llena todos los campos';
    } else if (!_regexCorreo.hasMatch(correo)) {
      error = 'El correo no es válido';
    } else if (telefono.length != 10) {
      error = 'El teléfono debe tener 10 dígitos';
    } else if (!_regexContrasena.hasMatch(contrasena)) {
      error = 'La contraseña no cumple los requisitos';
    } else if (contrasena != _verificar.text) {
      error = 'Las contraseñas no coinciden';
    }
    if (error != null) {
      mostrarMensaje(context, error, error: true);
      return;
    }

    setState(() => _guardando = true);
    if (await RepoUsuarios.existe(correo)) {
      if (!mounted) return;
      setState(() => _guardando = false);
      mostrarMensaje(context, 'Ese correo ya está registrado', error: true);
      return;
    }
    await RepoUsuarios.registrar(
      nombre: nombre,
      correo: correo,
      telefono: telefono,
      contrasena: contrasena,
    );
    await RepoUsuarios.guardarUltimo(correo);
    if (!mounted) return;
    await mostrarAlerta(
      context,
      titulo: 'Registro exitoso',
      texto:
          'Tu cuenta quedó lista. Inicia sesión y confirma con tu huella para entrar.',
      boton: 'Ir a iniciar sesión',
    );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _requisito(String texto, bool cumple) {
    final color = cumple ? Colores.verde : context.secundario;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(children: [
        Icon(cumple ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16, color: color),
        const SizedBox(width: 6),
        Text(texto, style: TextStyle(fontSize: 12, color: color)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _contrasena.text;
    return PantallaCentrada(
      child: Column(
        children: [
          Row(children: [
            IconButton(
              tooltip: 'Regresar',
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back, color: context.titulo),
            ),
            const Spacer(),
          ]),
          const Logo(alto: 110),
          const SizedBox(height: 12),
          Tarjeta(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Crea tu cuenta',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: context.titulo)),
                Text('Únete en busca de tu mejor versión',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.secundario)),
                const Etiqueta('Nombre completo'),
                TextField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      hintText: 'Nombre', prefixIcon: Icon(Icons.person_outline)),
                ),
                const Etiqueta('Correo'),
                TextField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      hintText: 'tucorreo@ejemplo.com',
                      prefixIcon: Icon(Icons.email_outlined)),
                ),
                const Etiqueta('Teléfono'),
                TextField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                      hintText: '10 dígitos',
                      prefixIcon: Icon(Icons.phone_outlined)),
                ),
                const Etiqueta('Contraseña'),
                TextField(
                  controller: _contrasena,
                  obscureText: _ocultar,
                  decoration: InputDecoration(
                    hintText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                          _ocultar ? Icons.visibility : Icons.visibility_off),
                      onPressed: () => setState(() => _ocultar = !_ocultar),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _requisito('Mínimo 8 caracteres', c.length >= 8),
                _requisito('Al menos 1 mayúscula', c.contains(RegExp(r'[A-Z]'))),
                _requisito('Al menos 1 minúscula', c.contains(RegExp(r'[a-z]'))),
                _requisito('Al menos 1 número', c.contains(RegExp(r'[0-9]'))),
                _requisito('Al menos 1 carácter especial (@ # \$ % & *)',
                    c.contains(RegExp(r'[@#$%&*]'))),
                const Etiqueta('Verificar contraseña'),
                TextField(
                  controller: _verificar,
                  obscureText: _ocultar,
                  decoration: const InputDecoration(
                      hintText: 'Repite tu contraseña',
                      prefixIcon: Icon(Icons.lock_outline)),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _guardando ? null : _registrar,
                  child: const Text('Registrarme'),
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
                const Text('¿Ya tienes cuenta?'),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Inicia sesión',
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
