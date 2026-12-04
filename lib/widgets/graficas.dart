import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Anillo de progreso de la meta diaria.
class AnilloProgreso extends StatelessWidget {
  final double progreso; // 0..1
  final double tamano;
  final Widget centro;

  const AnilloProgreso({
    super.key,
    required this.progreso,
    required this.centro,
    this.tamano = 150,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progreso),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, valor, _) => CustomPaint(
          painter: _PintorAnillo(valor, context.pista),
          child: Center(child: centro),
        ),
      ),
    );
  }
}

class _PintorAnillo extends CustomPainter {
  final double progreso;
  final Color pista;

  _PintorAnillo(this.progreso, this.pista);

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 14.0;
    final centro = size.center(Offset.zero);
    final radio = size.width / 2 - grosor / 2;
    final rect = Rect.fromCircle(center: centro, radius: radio);
    canvas.drawCircle(
      centro,
      radio,
      Paint()
        ..color = pista
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor,
    );
    if (progreso <= 0) return;
    final pintura = Paint()
      ..shader = const SweepGradient(
        colors: [Colores.azulClaro, Colores.verde, Colores.azulClaro],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = grosor;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progreso, false, pintura);
  }

  @override
  bool shouldRepaint(_PintorAnillo old) =>
      old.progreso != progreso || old.pista != pista;
}

/// Gráfica de barras simple (pasos por día, km por día, etc.).
class GraficaBarras extends StatelessWidget {
  final List<double> valores;
  final List<String> etiquetas;
  final int? resaltar; // índice de la barra en verde (hoy)
  final double alto;
  final String Function(double)? textoValor;

  const GraficaBarras({
    super.key,
    required this.valores,
    required this.etiquetas,
    this.resaltar,
    this.alto = 110,
    this.textoValor,
  });

  @override
  Widget build(BuildContext context) {
    final maximo = valores.fold<double>(0, math.max);
    return SizedBox(
      height: alto + (textoValor != null ? 34 : 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < valores.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: valores.length > 10 ? 1.5 : 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (textoValor != null)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(textoValor!(valores[i]),
                            style: TextStyle(
                                fontSize: 9, color: context.secundario)),
                      ),
                    const SizedBox(height: 2),
                    TweenAnimationBuilder<double>(
                      tween: Tween(
                          begin: 0,
                          end: maximo <= 0 ? 0 : valores[i] / maximo),
                      duration: const Duration(milliseconds: 500),
                      builder: (context, f, _) => Container(
                        height: math.max(4.0, alto * f),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: i == resaltar
                                ? const [Colores.verde, Color(0xFF17A88B)]
                                : valores[i] <= 0
                                    ? [context.pista, context.pista]
                                    : const [Colores.verde, Colores.azulClaro],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      etiquetas[i],
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(fontSize: 10, color: context.secundario),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Gráfica de líneas en tiempo real para los 3 ejes del acelerómetro.
class GraficaEjes extends StatelessWidget {
  final List<double> x, y, z;
  final double rango;
  final int capacidad;

  const GraficaEjes({
    super.key,
    required this.x,
    required this.y,
    required this.z,
    this.rango = 20,
    this.capacidad = 80,
  });

  static const colorX = Color(0xFFEF4444);
  static const colorY = Colores.verde;
  static const colorZ = Colores.azulClaro;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 90,
        width: double.infinity,
        child: CustomPaint(
          painter: _PintorEjes(
            [List.of(x), List.of(y), List.of(z)],
            rango,
            capacidad,
            context.pista,
          ),
        ),
      ),
    );
  }
}

class _PintorEjes extends CustomPainter {
  final List<List<double>> series;
  final double rango;
  final int capacidad;
  final Color guia;

  _PintorEjes(this.series, this.rango, this.capacidad, this.guia);

  @override
  void paint(Canvas canvas, Size size) {
    final medio = size.height / 2;
    canvas.drawLine(
        Offset(0, medio), Offset(size.width, medio), Paint()..color = guia);
    const colores = [GraficaEjes.colorX, GraficaEjes.colorY, GraficaEjes.colorZ];
    final paso = size.width / (capacidad - 1);
    for (var s = 0; s < series.length; s++) {
      final datos = series[s];
      if (datos.length < 2) continue;
      final camino = Path();
      final inicio = capacidad - datos.length;
      for (var i = 0; i < datos.length; i++) {
        final v = datos[i].clamp(-rango, rango).toDouble();
        final px = (inicio + i) * paso;
        final py = medio - (v / rango) * medio;
        if (i == 0) {
          camino.moveTo(px, py);
        } else {
          camino.lineTo(px, py);
        }
      }
      canvas.drawPath(
        camino,
        Paint()
          ..color = colores[s]
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_PintorEjes old) => true;
}

/// Nivel de burbuja que muestra la inclinación del celular (giroscopio/postura).
class NivelBurbuja extends StatelessWidget {
  final double inclinacion; // grados adelante/atrás
  final double lateral; // grados izquierda/derecha
  final double tamano;

  const NivelBurbuja({
    super.key,
    required this.inclinacion,
    required this.lateral,
    this.tamano = 120,
  });

  @override
  Widget build(BuildContext context) {
    final r = tamano / 2 - 14;
    final dx = (lateral / 45).clamp(-1.0, 1.0).toDouble() * r;
    final dy = (-inclinacion / 45).clamp(-1.0, 1.0).toDouble() * r;
    final guia = context.oscuro ? const Color(0xFF334155) : const Color(0xFFC9D8EE);
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: guia, width: 2),
        gradient: RadialGradient(colors: [
          context.oscuro ? const Color(0xFF1B2740) : Colors.white,
          context.oscuro ? const Color(0xFF13203A) : const Color(0xFFDCE8FB),
        ]),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: 1, height: tamano, color: guia),
          Container(width: tamano, height: 1, color: guia),
          Container(
            width: tamano * 0.4,
            height: tamano * 0.4,
            decoration: BoxDecoration(
                shape: BoxShape.circle, border: Border.all(color: guia)),
          ),
          AnimatedSlide(
            duration: const Duration(milliseconds: 120),
            offset: Offset(dx / 24, dy / 24),
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                color: Colores.verde,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x9922C0A0), blurRadius: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
