import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../controladores/actividad_controlador.dart';
import '../../controladores/entrenamiento_controlador.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../servicios/gps_servicio.dart';
import '../../servicios/permisos_servicio.dart';
import '../../widgets/comunes.dart';
import '../../widgets/mapa_ruta.dart';
import '../detalle_entreno_vista.dart';

/// Entrenamiento con GPS y mapa (RF-05, punto 5 de la lista).
class EntrenarPestana extends StatefulWidget {
  const EntrenarPestana({super.key});

  @override
  State<EntrenarPestana> createState() => _EntrenarPestanaState();
}

class _EntrenarPestanaState extends State<EntrenarPestana> {
  final _e = EntrenamientoControlador.instancia;
  final _a = ActividadControlador.instancia;
  final _mapa = MapController();
  bool _mapaListo = false;
  bool _seguir = true;
  LatLng? _posicion;
  int _puntosVistos = 0;

  @override
  void initState() {
    super.initState();
    _e.addListener(_alCambiarEntreno);
    _ubicarInicial();
  }

  @override
  void dispose() {
    _e.removeListener(_alCambiarEntreno);
    super.dispose();
  }

  /// Centra el mapa en la ubicación actual sin pedir permisos de golpe.
  Future<void> _ubicarInicial() async {
    try {
      if (!await Permission.locationWhenInUse.isGranted) return;
    } catch (_) {
      return;
    }
    final p = await GpsServicio.posicionActual();
    if (p == null || !mounted) return;
    setState(() => _posicion = LatLng(p.latitude, p.longitude));
    _mover();
  }

  void _alCambiarEntreno() {
    final ruta = _e.ruta;
    if (ruta.length != _puntosVistos && ruta.isNotEmpty) {
      _puntosVistos = ruta.length;
      _posicion = LatLng(ruta.last.lat, ruta.last.lng);
      _mover();
    }
  }

  void _mover() {
    final p = _posicion;
    if (!_mapaListo || !_seguir || p == null) return;
    try {
      _mapa.move(p, _mapa.camera.zoom < 15 ? 16 : _mapa.camera.zoom);
    } catch (_) {}
  }

  Future<void> _centrar() async {
    setState(() => _seguir = true);
    if (_posicion == null) {
      final ok =
          await PermisosServicio.solicitar(context, PermisosServicio.ubicacion);
      if (ok) await _ubicarInicial();
    } else {
      _mover();
    }
  }

  Future<void> _finalizar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.flag_outlined, size: 40),
        title: const Text('¿Terminar entrenamiento?'),
        content: const Text('Se guardará en tu historial.',
            textAlign: TextAlign.center),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Seguir')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colores.rojo),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Terminar')),
        ],
      ),
    );
    if (ok != true) return;
    final resultado = await _e.finalizar();
    _puntosVistos = 0;
    if (!mounted) return;
    if (resultado == null) {
      mostrarMensaje(context, 'Fue muy corto (menos de 10 s), no se guardó',
          error: true);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _Resumen(resultado: resultado),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_e, _a]),
      builder: (context, _) {
        return Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Listener(
                      onPointerDown: (_) => _seguir = false,
                      child: MapaRuta(
                        ruta: _e.ruta,
                        posicionActual: _posicion,
                        controlador: _mapa,
                        alEstarListo: () {
                          _mapaListo = true;
                          _mover();
                        },
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: _chipGps(),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: context.oscuro ? const Color(0xFF111A2B) : Colors.white,
                      elevation: 3,
                      borderRadius: BorderRadius.circular(12),
                      child: IconButton(
                        tooltip: 'Centrar en mi ubicación',
                        onPressed: _centrar,
                        icon: Icon(
                          _seguir ? Icons.my_location : Icons.location_searching,
                          color: context.titulo,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _panel(context),
          ],
        );
      },
    );
  }

  Widget _chipGps() {
    final (texto, color) = switch (_e.gps) {
      EstadoGps.bueno => (
          'GPS · señal buena (±${_e.precisionGps?.round() ?? 0} m)',
          Colores.verde
        ),
      EstadoGps.debil => (
          'GPS · señal débil (±${_e.precisionGps?.round() ?? 0} m)',
          Colores.ambar
        ),
      EstadoGps.buscando => ('Buscando GPS…', Colores.azulClaro),
      EstadoGps.sinPermiso => ('Sin GPS · distancia por pasos', Colores.naranja),
      EstadoGps.error => ('GPS no disponible', Colores.rojo),
      EstadoGps.apagado => ('GPS en espera', Colores.gris),
    };
    return Container(
      decoration: BoxDecoration(
        color: context.oscuro ? const Color(0xFF111A2B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x26000000), blurRadius: 6)],
      ),
      child: Pastilla(texto, color: color, punto: true),
    );
  }

  Widget _panel(BuildContext context) {
    final fondo = context.oscuro ? const Color(0xFF111A2B) : Colors.white;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 12)],
      ),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: _e.enCurso ? _panelActivo(context) : _panelInicio(context),
    );
  }

  Widget _panelInicio(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Listo para entrenar',
            style: TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, color: context.titulo)),
        const SizedBox(height: 4),
        Text(
          'Registramos tu ruta con GPS, tus pasos con el podómetro y la intensidad con el acelerómetro.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: context.secundario),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colores.verde),
            onPressed: () => _e.iniciar(context),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Iniciar entrenamiento'),
          ),
        ),
      ],
    );
  }

  Widget _panelActivo(BuildContext context) {
    final pausado = _e.estado == EstadoEntreno.pausado;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(pausado ? 'EN PAUSA' : 'TIEMPO',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: pausado ? Colores.ambar : context.secundario)),
        Text(
          Formato.cronometro(_e.tiempo),
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w800,
            color: context.titulo,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.route,
                  valor: Formato.distancia(_e.distancia),
                  titulo: 'Distancia',
                  color: Colores.verde)),
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.speed,
                  valor: '${_e.velocidadKmh.toStringAsFixed(1)} km/h',
                  titulo: 'Velocidad')),
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.timer_outlined,
                  valor: Formato.ritmo(_e.tiempo.inSeconds, _e.distancia),
                  titulo: 'Ritmo min/km',
                  color: Colores.azul)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.directions_walk,
                  valor: Formato.miles(_e.pasos),
                  titulo: 'Pasos')),
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.bolt,
                  valor: '${_a.cadencia}',
                  titulo: 'Cadencia ppm',
                  color: Colores.verde)),
          Expanded(
              child: Metrica(
                  conFondo: false,
                  icono: Icons.local_fire_department,
                  valor: _a.perfil.peso > 0 ? '${_e.calorias.round()}' : '--',
                  titulo: 'kcal',
                  color: Colores.naranja)),
        ]),
        const SizedBox(height: 10),
        Pastilla(
          'Intensidad: ${_a.intensidad.texto}',
          color: _a.activo ? Colores.naranja : Colores.gris,
          icono: Icons.bolt,
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: pausado ? Colores.verde : Colores.ambar,
                side: BorderSide(
                    color: pausado ? Colores.verde : Colores.ambar, width: 1.5),
              ),
              onPressed: pausado ? _e.reanudar : _e.pausar,
              icon: Icon(pausado ? Icons.play_arrow : Icons.pause),
              label: Text(pausado ? 'Reanudar' : 'Pausar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colores.rojo),
              onPressed: _finalizar,
              icon: const Icon(Icons.stop),
              label: const Text('Finalizar'),
            ),
          ),
        ]),
      ],
    );
  }
}

/// Resumen al terminar: datos principales y logros desbloqueados.
class _Resumen extends StatelessWidget {
  final ResultadoEntreno resultado;

  const _Resumen({required this.resultado});

  @override
  Widget build(BuildContext context) {
    final e = resultado.entrenamiento;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 48, color: Colores.ambar),
            Text('¡Entrenamiento guardado!',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: context.titulo)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: Metrica(
                      icono: Icons.route,
                      valor: Formato.distancia(e.distanciaM),
                      titulo: 'Distancia',
                      color: Colores.verde)),
              const SizedBox(width: 8),
              Expanded(
                  child: Metrica(
                      icono: Icons.timer_outlined,
                      valor: Formato.duracionCorta(e.duracionSeg),
                      titulo: 'Tiempo')),
              const SizedBox(width: 8),
              Expanded(
                  child: Metrica(
                      icono: Icons.local_fire_department,
                      valor: '${e.calorias.round()}',
                      titulo: 'kcal',
                      color: Colores.naranja)),
            ]),
            if (resultado.logrosNuevos.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Logros desbloqueados',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: context.titulo)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final l in resultado.logrosNuevos)
                    Pastilla('${l.emoji} ${l.titulo}', color: Colores.ambar),
                ],
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                nav.push(MaterialPageRoute(
                    builder: (_) => DetalleEntrenoVista(entrenamiento: e)));
              },
              child: const Text('Ver ruta y detalle'),
            ),
            const SizedBox(height: 8),
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar')),
          ],
        ),
      ),
    );
  }
}
