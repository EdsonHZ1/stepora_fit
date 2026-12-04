import 'package:flutter/material.dart';

import '../core/formato.dart';
import '../core/tema.dart';
import '../datos/base_datos.dart';
import '../datos/modelos.dart';
import '../widgets/comunes.dart';
import '../widgets/mapa_ruta.dart';

/// Detalle de un entrenamiento guardado: ruta en el mapa y estadísticas.
class DetalleEntrenoVista extends StatelessWidget {
  final Entrenamiento entrenamiento;

  const DetalleEntrenoVista({super.key, required this.entrenamiento});

  Future<void> _borrar(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Borrar entrenamiento?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colores.rojo),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Borrar')),
        ],
      ),
    );
    final id = entrenamiento.id;
    if (ok != true || id == null) return;
    await BaseDatos.instancia.borrarEntrenamiento(id);
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final e = entrenamiento;
    return Scaffold(
      appBar: AppBar(
        title: Text(Formato.fechaSesion(e.inicio)),
        actions: [
          IconButton(
            tooltip: 'Borrar',
            onPressed: () => _borrar(context),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Fondo(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                height: 300,
                child: e.ruta.length >= 2
                    ? MapaRuta(ruta: e.ruta, interactivo: false)
                    : Container(
                        color: context.tarjeta,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Este entrenamiento no tiene ruta GPS.\nLa distancia se calculó con tus pasos.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.secundario),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 14),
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
                      icono: Icons.speed,
                      valor: e.velocidadKmh.toStringAsFixed(1),
                      titulo: 'km/h prom.')),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                  child: Metrica(
                      icono: Icons.av_timer,
                      valor: Formato.ritmo(e.duracionSeg, e.distanciaM),
                      titulo: 'Ritmo min/km',
                      color: Colores.azul)),
              const SizedBox(width: 8),
              Expanded(
                  child: Metrica(
                      icono: Icons.directions_walk,
                      valor: Formato.miles(e.pasos),
                      titulo: 'Pasos')),
              const SizedBox(width: 8),
              Expanded(
                  child: Metrica(
                      icono: Icons.local_fire_department,
                      valor: '${e.calorias.round()}',
                      titulo: 'kcal',
                      color: Colores.naranja)),
            ]),
            const SizedBox(height: 14),
            Tarjeta(
              child: Row(
                children: [
                  const Icon(Icons.place_outlined, color: Colores.azulClaro),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${e.ruta.length} puntos GPS registrados',
                      style: TextStyle(color: context.secundario),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
