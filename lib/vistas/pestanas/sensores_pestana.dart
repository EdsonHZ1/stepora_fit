import 'package:flutter/material.dart';

import '../../controladores/actividad_controlador.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../widgets/comunes.dart';
import '../../widgets/graficas.dart';

/// Sensores en tiempo real: acelerómetro (RF-03), giroscopio (RF-04) y podómetro.
///
/// El giroscopio solo se escucha mientras esta pestaña está abierta para
/// ahorrar batería (RNF-01).
class SensoresPestana extends StatefulWidget {
  const SensoresPestana({super.key});

  @override
  State<SensoresPestana> createState() => _SensoresPestanaState();
}

class _SensoresPestanaState extends State<SensoresPestana> {
  final _a = ActividadControlador.instancia;

  @override
  void initState() {
    super.initState();
    _a.usarGiroscopio();
  }

  @override
  void dispose() {
    _a.soltarGiroscopio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _a,
      builder: (context, _) {
        final enVivo = _a.acelerometro == EstadoSensor.activo ||
            _a.giroscopio == EstadoSensor.activo;
        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Sensores',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: context.titulo)),
                ),
                Pastilla(enVivo ? 'En vivo' : 'En espera',
                    color: enVivo ? Colores.verde : Colores.gris, punto: true),
              ],
            ),
            const SizedBox(height: 12),
            _acelerometro(context),
            const SizedBox(height: 12),
            _giroscopio(context),
            const SizedBox(height: 12),
            _podometro(context),
            const SizedBox(height: 12),
            _disponibilidad(context),
          ],
        );
      },
    );
  }

  // ---------------- Acelerómetro ----------------

  Widget _acelerometro(BuildContext context) {
    final color = switch (_a.intensidad) {
      Intensidad.reposo => Colores.gris,
      Intensidad.ligera => Colores.verde,
      Intensidad.moderada => Colores.naranja,
      Intensidad.intensa => Colores.rojo,
    };
    return Tarjeta(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloTarjeta(
            'Acelerómetro',
            icono: Icons.bolt,
            derecha: _a.acelerometro == EstadoSensor.activo
                ? Pastilla('Intensidad: ${_a.intensidad.texto}', color: color)
                : null,
          ),
          const SizedBox(height: 8),
          if (_a.acelerometro == EstadoSensor.noDisponible)
            const _SinSensor('Este celular no tiene acelerómetro.')
          else ...[
            GraficaEjes(
              x: _a.hx,
              y: _a.hy,
              z: _a.hz,
              capacidad: ActividadControlador.historial,
            ),
            const SizedBox(height: 6),
            _Eje('X', _a.ax, GraficaEjes.colorX),
            _Eje('Y', _a.ay, GraficaEjes.colorY),
            _Eje('Z', _a.az, GraficaEjes.colorZ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: _Dato('Magnitud',
                        '${_a.magnitud.toStringAsFixed(1)} m/s²')),
                Expanded(
                    child: _Dato('Ritmo zancada', '${_a.cadencia} ppm')),
                Expanded(
                    child: _Dato('Estado', _a.activo ? 'Activo' : 'Inactivo')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- Giroscopio ----------------

  Widget _giroscopio(BuildContext context) {
    String grados(double g, String pos, String neg) {
      final v = g.abs().round();
      if (v == 0) return '0°';
      return '$v° ${g > 0 ? pos : neg}';
    }

    return Tarjeta(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloTarjeta(
            'Giroscopio · Postura',
            icono: Icons.screen_rotation_alt,
            derecha: Pastilla(_a.orientacion, color: Colores.azulClaro),
          ),
          const SizedBox(height: 10),
          if (_a.giroscopio == EstadoSensor.noDisponible)
            const _SinSensor(
                'Este celular no tiene giroscopio. La inclinación se calcula con el acelerómetro.'),
          Row(
            children: [
              NivelBurbuja(
                inclinacion: _a.inclinacion,
                lateral: _a.lateral,
                tamano: 118,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    _Fila('Inclinación',
                        grados(_a.inclinacion, 'atrás', 'adelante')),
                    _Fila('Lateral', grados(_a.lateral, 'derecha', 'izquierda')),
                    Divider(color: context.pista, height: 14),
                    _Fila('Giro X', '${_a.gx.toStringAsFixed(2)} rad/s'),
                    _Fila('Giro Y', '${_a.gy.toStringAsFixed(2)} rad/s'),
                    _Fila('Giro Z', '${_a.gz.toStringAsFixed(2)} rad/s'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text.rich(
            TextSpan(
              text: 'Último giro detectado: ',
              style: TextStyle(fontSize: 12, color: context.secundario),
              children: [
                TextSpan(
                  text: _a.ultimoGiro,
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- Podómetro ----------------

  Widget _podometro(BuildContext context) {
    final (texto, color) = switch (_a.podometro) {
      EstadoSensor.activo => ('Activo', Colores.verde),
      EstadoSensor.esperando => ('Esperando pasos', Colores.azulClaro),
      EstadoSensor.sinPermiso => ('Sin permiso', Colores.naranja),
      EstadoSensor.noDisponible => ('No disponible', Colores.rojo),
      EstadoSensor.pausado => ('En pausa', Colores.gris),
    };
    final peaton = _a.estadoPeaton == 'walking'
        ? 'caminando'
        : _a.estadoPeaton == 'stopped'
            ? 'detenido'
            : 'sin datos';
    return Tarjeta(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.directions_walk, color: Colores.azulClaro, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Podómetro',
                    style: TextStyle(fontWeight: FontWeight.w800)),
                Text(
                    'Estado: $peaton · ${Formato.miles(_a.pasosHoy)} pasos hoy',
                    style: TextStyle(fontSize: 12, color: context.secundario)),
              ],
            ),
          ),
          Pastilla(texto, color: color),
        ],
      ),
    );
  }

  // ---------------- Disponibilidad (RNF-04) ----------------

  Widget _disponibilidad(BuildContext context) {
    Widget chip(String nombre, EstadoSensor e) {
      final (texto, color) = switch (e) {
        EstadoSensor.activo => ('✓ $nombre', Colores.verde),
        EstadoSensor.noDisponible => ('✗ $nombre', Colores.rojo),
        EstadoSensor.sinPermiso => ('! $nombre', Colores.naranja),
        _ => ('… $nombre', Colores.gris),
      };
      return Pastilla(texto, color: color);
    }

    return Tarjeta(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloTarjeta('Disponibilidad de sensores',
              icono: Icons.fact_check_outlined),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              chip('Podómetro', _a.podometro),
              chip('Acelerómetro', _a.acelerometro),
              chip('Giroscopio', _a.giroscopio),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Si a tu celular le falta algún sensor, la app sigue funcionando con los demás.',
            style: TextStyle(fontSize: 12, color: context.secundario),
          ),
        ],
      ),
    );
  }
}

class _Eje extends StatelessWidget {
  final String nombre;
  final double valor;
  final Color color;

  const _Eje(this.nombre, this.valor, this.color);

  @override
  Widget build(BuildContext context) {
    final f = (valor.abs() / 20).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
              width: 16,
              child: Text(nombre,
                  style: TextStyle(fontWeight: FontWeight.w800, color: color))),
          Expanded(
            child: LayoutBuilder(builder: (context, c) {
              final mitad = c.maxWidth / 2;
              return SizedBox(
                height: 8,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                          color: context.pista,
                          borderRadius: BorderRadius.circular(4)),
                    ),
                    Positioned(
                      left: valor >= 0 ? mitad : mitad - mitad * f,
                      width: mitad * f,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          SizedBox(
            width: 58,
            child: Text(valor.toStringAsFixed(2),
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 13, fontFeatures: [FontFeature.tabularFigures()])),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final String titulo;
  final String valor;

  const _Dato(this.titulo, this.valor);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(valor,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
        Text(titulo,
            style: TextStyle(fontSize: 11, color: context.secundario)),
      ],
    );
  }
}

class _Fila extends StatelessWidget {
  final String titulo;
  final String valor;

  const _Fila(this.titulo, this.valor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
              child: Text(titulo,
                  style: TextStyle(fontSize: 13, color: context.secundario))),
          Text(valor,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _SinSensor extends StatelessWidget {
  final String texto;

  const _SinSensor(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colores.naranja.withAlpha(30),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.sensors_off, color: Colores.naranja),
        const SizedBox(width: 8),
        Expanded(child: Text(texto, style: const TextStyle(fontSize: 13))),
      ]),
    );
  }
}
