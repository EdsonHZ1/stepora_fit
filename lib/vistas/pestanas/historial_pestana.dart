import 'package:flutter/material.dart';

import '../../controladores/actividad_controlador.dart';
import '../../controladores/sesion.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../datos/base_datos.dart';
import '../../datos/modelos.dart';
import '../../widgets/comunes.dart';
import '../../widgets/graficas.dart';
import '../detalle_entreno_vista.dart';

enum _Rango { semana, mes, todo }

/// Historial de entrenamientos y estadísticas acumuladas (RF-06).
class HistorialPestana extends StatefulWidget {
  const HistorialPestana({super.key});

  @override
  State<HistorialPestana> createState() => _HistorialPestanaState();
}

class _HistorialPestanaState extends State<HistorialPestana> {
  final _a = ActividadControlador.instancia;
  _Rango _rango = _Rango.semana;
  bool _cargando = true;
  List<Entrenamiento> _entrenos = [];
  List<double> _valores = [];
  List<String> _etiquetas = [];
  int _pasosRango = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    if (!_cargando) setState(() => _cargando = true);
    final usuario = Sesion.correo;
    final bd = BaseDatos.instancia;
    final hoy = Formato.soloDia(DateTime.now());

    DateTime? desde;
    final valores = <double>[];
    final etiquetas = <String>[];
    var pasosRango = 0;

    final dias = await bd.todosLosDias(usuario);
    final porDia = {for (final d in dias) d.fecha: d.pasos};
    porDia[Formato.claveDia(hoy)] = _a.pasosHoy;

    switch (_rango) {
      case _Rango.semana:
      case _Rango.mes:
        final n = _rango == _Rango.semana ? 7 : 30;
        desde = hoy.subtract(Duration(days: n - 1));
        for (var i = n - 1; i >= 0; i--) {
          final d = hoy.subtract(Duration(days: i));
          final p = porDia[Formato.claveDia(d)] ?? 0;
          pasosRango += p;
          valores.add(p.toDouble());
          etiquetas.add(_rango == _Rango.semana
              ? Formato.diaCorto(d)
              : (i % 5 == 0 ? '${d.day}' : ''));
        }
      case _Rango.todo:
        desde = null;
        for (var i = 5; i >= 0; i--) {
          final mes = DateTime(hoy.year, hoy.month - i, 1);
          final prefijo =
              '${mes.year}-${mes.month.toString().padLeft(2, '0')}';
          var suma = 0;
          porDia.forEach((fecha, p) {
            if (fecha.startsWith(prefijo)) suma += p;
          });
          pasosRango += suma;
          valores.add(suma.toDouble());
          etiquetas.add(Formato.mes(mes));
        }
    }

    final entrenos = await bd.entrenamientos(usuario, desde: desde);
    if (!mounted) return;
    setState(() {
      _entrenos = entrenos;
      _valores = valores;
      _etiquetas = etiquetas;
      _pasosRango = pasosRango;
      _cargando = false;
    });
  }

  static String _textoPasos(double v) => v >= 1000
      ? '${(v / 1000).toStringAsFixed(1)}k'
      : v.toStringAsFixed(0);

  Future<void> _abrir(Entrenamiento e) async {
    final borrado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => DetalleEntrenoVista(entrenamiento: e)),
    );
    if (borrado == true) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final km = _entrenos.fold<double>(0, (s, e) => s + e.distanciaM) / 1000;
    final seg = _entrenos.fold<int>(0, (s, e) => s + e.duracionSeg);
    final kcal = _entrenos.fold<double>(0, (s, e) => s + e.calorias);

    return RefreshIndicator(
      onRefresh: _cargar,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
          Text('Historial',
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: context.titulo)),
          const SizedBox(height: 12),
          SegmentedButton<_Rango>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: _Rango.semana, label: Text('Semana')),
              ButtonSegment(value: _Rango.mes, label: Text('Mes')),
              ButtonSegment(value: _Rango.todo, label: Text('6 meses')),
            ],
            selected: {_rango},
            onSelectionChanged: (s) {
              setState(() => _rango = s.first);
              _cargar();
            },
          ),
          const SizedBox(height: 12),
          Tarjeta(
            child: Column(
              children: [
                TituloTarjeta(
                  _rango == _Rango.todo ? 'Pasos por mes' : 'Pasos por día',
                  derecha: Text('${Formato.miles(_pasosRango)} total',
                      style: TextStyle(
                          fontSize: 12, color: context.secundario)),
                ),
                const SizedBox(height: 10),
                if (_cargando)
                  const SizedBox(
                      height: 130,
                      child: Center(child: CircularProgressIndicator()))
                else
                  GraficaBarras(
                    valores: _valores,
                    etiquetas: _etiquetas,
                    resaltar: _rango == _Rango.todo ? null : _valores.length - 1,
                    alto: 100,
                    textoValor: _rango == _Rango.semana ? _textoPasos : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: Metrica(
                    icono: Icons.fitness_center,
                    valor: '${_entrenos.length}',
                    titulo: 'Sesiones')),
            const SizedBox(width: 8),
            Expanded(
                child: Metrica(
                    icono: Icons.route,
                    valor: km.toStringAsFixed(1),
                    titulo: 'km',
                    color: Colores.verde)),
            const SizedBox(width: 8),
            Expanded(
                child: Metrica(
                    icono: Icons.timer_outlined,
                    valor: Formato.duracionCorta(seg),
                    titulo: 'Tiempo')),
            const SizedBox(width: 8),
            Expanded(
                child: Metrica(
                    icono: Icons.local_fire_department,
                    valor: Formato.miles(kcal),
                    titulo: 'kcal',
                    color: Colores.naranja)),
          ]),
          const SizedBox(height: 16),
          TituloTarjeta('Entrenamientos', icono: Icons.list_alt),
          const SizedBox(height: 8),
          if (!_cargando && _entrenos.isEmpty)
            Tarjeta(
              child: Column(children: [
                const Icon(Icons.directions_run,
                    size: 40, color: Colores.azulClaro),
                const SizedBox(height: 6),
                Text('Aún no hay entrenamientos en este periodo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.secundario)),
              ]),
            ),
          for (final e in _entrenos) ...[
            _TarjetaEntreno(e, onTap: () => _abrir(e)),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _TarjetaEntreno extends StatelessWidget {
  final Entrenamiento e;
  final VoidCallback onTap;

  const _TarjetaEntreno(this.e, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: context.oscuro
                  ? const Color(0xFF1B2740)
                  : const Color(0xFFEAF0E6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: CustomPaint(painter: _MiniRuta(e.ruta)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Formato.fechaSesion(e.inicio),
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  '${Formato.duracionCorta(e.duracionSeg)} · '
                  '${Formato.miles(e.pasos)} pasos · ${e.calorias.round()} kcal',
                  style: TextStyle(fontSize: 12, color: context.secundario),
                ),
              ],
            ),
          ),
          Text(Formato.distancia(e.distanciaM),
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: context.titulo)),
          Icon(Icons.chevron_right, color: context.secundario),
        ],
      ),
    );
  }
}

/// Dibujo pequeño de la ruta para la lista.
class _MiniRuta extends CustomPainter {
  final List<PuntoRuta> ruta;

  _MiniRuta(this.ruta);

  @override
  void paint(Canvas canvas, Size size) {
    if (ruta.length < 2) {
      final icono = TextPainter(
        text: const TextSpan(text: '🏃', style: TextStyle(fontSize: 24)),
        textDirection: TextDirection.ltr,
      )..layout();
      icono.paint(
          canvas,
          Offset((size.width - icono.width) / 2,
              (size.height - icono.height) / 2));
      return;
    }
    var minLat = ruta.first.lat, maxLat = ruta.first.lat;
    var minLng = ruta.first.lng, maxLng = ruta.first.lng;
    for (final p in ruta) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }
    const margen = 8.0;
    final ancho = size.width - margen * 2;
    final alto = size.height - margen * 2;
    final rLat = (maxLat - minLat) == 0 ? 1e-9 : maxLat - minLat;
    final rLng = (maxLng - minLng) == 0 ? 1e-9 : maxLng - minLng;
    final escala = (ancho / rLng) < (alto / rLat) ? ancho / rLng : alto / rLat;

    Offset a(PuntoRuta p) => Offset(
          margen + (p.lng - minLng) * escala + (ancho - rLng * escala) / 2,
          margen + (maxLat - p.lat) * escala + (alto - rLat * escala) / 2,
        );

    final camino = Path()..moveTo(a(ruta.first).dx, a(ruta.first).dy);
    for (final p in ruta.skip(1)) {
      final o = a(p);
      camino.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(
      camino,
      Paint()
        ..color = Colores.azulClaro
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(a(ruta.first), 3.5, Paint()..color = Colores.verde);
  }

  @override
  bool shouldRepaint(_MiniRuta old) => old.ruta != ruta;
}
