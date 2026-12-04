import 'package:flutter/material.dart';

import '../controladores/actividad_controlador.dart';
import '../controladores/entrenamiento_controlador.dart';
import '../controladores/sesion.dart';
import '../widgets/comunes.dart';
import 'login_vista.dart';
import 'pestanas/entrenar_pestana.dart';
import 'pestanas/historial_pestana.dart';
import 'pestanas/inicio_pestana.dart';
import 'pestanas/perfil_pestana.dart';
import 'pestanas/sensores_pestana.dart';

/// Contenedor principal con el menú inferior de 5 pestañas.
///
/// RNF-01: observa el ciclo de vida de la app. Al minimizarla (onPause)
/// cancela los listeners de sensores; al volver los reanuda.
class PrincipalVista extends StatefulWidget {
  const PrincipalVista({super.key});

  @override
  State<PrincipalVista> createState() => _PrincipalVistaState();
}

class _PrincipalVistaState extends State<PrincipalVista>
    with WidgetsBindingObserver {
  final _actividad = ActividadControlador.instancia;
  final _entreno = EntrenamientoControlador.instancia;
  int _pestana = 0;
  bool _cerrando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _actividad.addListener(_revisarLogros);
    _actividad.iniciar(Sesion.correo);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _actividad.removeListener(_revisarLogros);
    if (!_cerrando) _actividad.pausarSensores();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        // Durante un entrenamiento el podómetro y el GPS siguen activos.
        _actividad.pausarSensores(mantenerPodometro: _entreno.enCurso);
      case AppLifecycleState.resumed:
        _actividad.reanudarSensores();
      default:
        break;
    }
  }

  void _revisarLogros() {
    if (_actividad.logrosPendientes.isEmpty || !mounted) return;
    final logros = List.of(_actividad.logrosPendientes);
    _actividad.logrosPendientes.clear();
    for (final l in logros) {
      mostrarMensaje(context, '${l.emoji}  Logro desbloqueado: ${l.titulo}');
    }
  }

  Future<void> _iniciarEntrenamiento() async {
    setState(() => _pestana = 1);
    await _entreno.iniciar(context);
  }

  Future<void> _cerrarSesion() async {
    if (_entreno.enCurso) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Entrenamiento en curso'),
          content: const Text(
              'Si cierras sesión el entrenamiento actual no se guardará.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Cerrar sesión')),
          ],
        ),
      );
      if (ok != true) return;
      await _entreno.cancelar();
    }
    _cerrando = true;
    await _actividad.detener();
    Sesion.cerrar();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginVista()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final paginas = [
      InicioPestana(alIniciarEntreno: _iniciarEntrenamiento),
      const EntrenarPestana(),
      const SensoresPestana(),
      const HistorialPestana(),
      PerfilPestana(alCerrarSesion: _cerrarSesion),
    ];

    return Scaffold(
      body: Fondo(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(_pestana),
              child: paginas[_pestana],
            ),
          ),
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _entreno,
        builder: (context, _) => NavigationBar(
          selectedIndex: _pestana,
          onDestinationSelected: (i) => setState(() => _pestana = i),
          destinations: [
            const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Inicio'),
            NavigationDestination(
                icon: Badge(
                  isLabelVisible: _entreno.enCurso,
                  backgroundColor: Colors.red,
                  smallSize: 9,
                  child: const Icon(Icons.directions_run_outlined),
                ),
                selectedIcon: const Icon(Icons.directions_run),
                label: 'Entrenar'),
            const NavigationDestination(
                icon: Icon(Icons.sensors_outlined),
                selectedIcon: Icon(Icons.sensors),
                label: 'Sensores'),
            const NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'Historial'),
            const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Perfil'),
          ],
        ),
      ),
    );
  }
}
