import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../controladores/actividad_controlador.dart';
import '../controladores/sesion.dart';
import '../core/tema.dart';
import '../datos/repo_usuarios.dart';
import '../servicios/biometria_servicio.dart';
import '../servicios/permisos_servicio.dart';
import '../widgets/comunes.dart';
import 'principal_vista.dart';

/// Pantalla "Antes de empezar": explica cada permiso y lo pide (RNF-02).
class PermisosVista extends StatefulWidget {
  final bool primeraVez;

  const PermisosVista({super.key, this.primeraVez = false});

  @override
  State<PermisosVista> createState() => _PermisosVistaState();
}

class _PermisosVistaState extends State<PermisosVista>
    with WidgetsBindingObserver {
  final Map<Permission, PermissionStatus> _estados = {};
  EstadoBiometria? _huella;

  static const _lista = [
    PermisosServicio.ubicacion,
    PermisosServicio.actividad,
    PermisosServicio.notificaciones,
    PermisosServicio.ubicacionSegundoPlano,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _actualizar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Al volver de Ajustes se refrescan los estados.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _actualizar();
  }

  Future<void> _actualizar() async {
    for (final p in _lista) {
      try {
        _estados[p.permiso] = await p.permiso.status;
      } catch (_) {
        _estados[p.permiso] = PermissionStatus.denied;
      }
    }
    _huella = await BiometriaServicio.estado();
    if (mounted) setState(() {});
  }

  Future<void> _pedir(InfoPermiso info) async {
    await PermisosServicio.solicitar(context, info);
    if (info.permiso == Permission.activityRecognition &&
        ActividadControlador.instancia.usuario.isNotEmpty) {
      await ActividadControlador.instancia.reintentarPodometro();
    }
    await _actualizar();
  }

  Future<void> _pedirTodos() async {
    for (final info in _lista) {
      if (info.opcional) continue;
      if (!mounted) return;
      await PermisosServicio.solicitar(context, info);
    }
    await _actualizar();
  }

  Future<void> _continuar() async {
    if (widget.primeraVez) {
      await RepoUsuarios.marcarPermisosVistos(Sesion.correo);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const PrincipalVista()));
    } else {
      Navigator.of(context).pop();
    }
  }

  Widget _fila(InfoPermiso info) {
    final estado = _estados[info.permiso];
    final concedido = estado != null && (estado.isGranted || estado.isLimited);
    return _Fila(
      icono: info.icono,
      titulo: info.titulo + (info.opcional ? ' (opcional)' : ''),
      texto: info.explicacion,
      chip: concedido
          ? const Pastilla('Permitido', color: Colores.verde)
          : estado != null && estado.isPermanentlyDenied
              ? const Pastilla('En Ajustes', color: Colores.naranja)
              : const Pastilla('Permitir', color: Colores.azulClaro),
      onTap: concedido ? null : () => _pedir(info),
    );
  }

  @override
  Widget build(BuildContext context) {
    final huella = switch (_huella) {
      EstadoBiometria.lista => const Pastilla('Configurada'),
      EstadoBiometria.sinHuellaRegistrada =>
        const Pastilla('Sin registrar', color: Colores.naranja),
      EstadoBiometria.sinSensor =>
        const Pastilla('No disponible', color: Colores.gris),
      null => const Pastilla('...', color: Colores.gris),
    };

    return PantallaCentrada(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.primeraVez)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.arrow_back, color: context.titulo),
              ),
            ),
          const Center(child: Logo(alto: 90)),
          const SizedBox(height: 10),
          Text(widget.primeraVez ? 'Antes de empezar' : 'Permisos y sensores',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: context.titulo)),
          const SizedBox(height: 4),
          Text(
            'Stepora Fit usa estos sensores. Toca cada uno para ver para qué sirve y darle permiso.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.secundario),
          ),
          const SizedBox(height: 16),
          for (final info in _lista) ...[
            _fila(info),
            const SizedBox(height: 10),
          ],
          _Fila(
            icono: Icons.fingerprint,
            titulo: 'Huella digital',
            texto: 'Para proteger el acceso a tu cuenta.',
            chip: huella,
          ),
          const SizedBox(height: 10),
          const _Fila(
            icono: Icons.screen_rotation_alt,
            titulo: 'Movimiento',
            texto:
                'Acelerómetro y giroscopio para medir intensidad y postura. No necesitan permiso.',
            chip: Pastilla('Disponible', color: Colores.azulClaro),
          ),
          const SizedBox(height: 20),
          if (widget.primeraVez) ...[
            OutlinedButton(
              onPressed: _pedirTodos,
              child: const Text('Permitir los necesarios'),
            ),
            const SizedBox(height: 10),
          ],
          ElevatedButton(onPressed: _continuar, child: const Text('Continuar')),
          const SizedBox(height: 8),
          Text('Puedes cambiarlos cuando quieras en Perfil > Permisos',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.secundario)),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String texto;
  final Widget chip;
  final VoidCallback? onTap;

  const _Fila({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.chip,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colores.azulClaro.withAlpha(36),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icono, color: context.titulo),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 2),
                Text(texto,
                    style: TextStyle(fontSize: 12, color: context.secundario)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          chip,
        ],
      ),
    );
  }
}
