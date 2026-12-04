import 'package:flutter/material.dart';

import '../../controladores/actividad_controlador.dart';
import '../../controladores/entrenamiento_controlador.dart';
import '../../controladores/sesion.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../servicios/permisos_servicio.dart';
import '../../widgets/comunes.dart';
import '../../widgets/graficas.dart';

/// Dashboard principal con métricas en tiempo real (punto 8 de la lista).
class InicioPestana extends StatelessWidget {
  final VoidCallback alIniciarEntreno;

  const InicioPestana({super.key, required this.alIniciarEntreno});

  @override
  Widget build(BuildContext context) {
    final a = ActividadControlador.instancia;
    final e = EntrenamientoControlador.instancia;

    return ListenableBuilder(
      listenable: Listenable.merge([a, e]),
      builder: (context, _) {
        final hoy = DateTime.now();
        // Pasos de los últimos 7 días (el último es hoy).
        final dias = [
          for (var i = 6; i >= 0; i--) hoy.subtract(Duration(days: i)),
        ];
        final valores = [
          for (final d in dias)
            Formato.claveDia(d) == Formato.claveDia(hoy)
                ? a.pasosHoy.toDouble()
                : (a.semana[Formato.claveDia(d)]?.pasos ?? 0).toDouble(),
        ];
        final conDatos = valores.where((v) => v > 0).toList();
        final promedio = conDatos.isEmpty
            ? 0
            : conDatos.reduce((x, y) => x + y) / conDatos.length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          children: [
            // Encabezado
            Row(
              children: [
                const Logo(alto: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Formato.fechaLarga(hoy),
                          style: TextStyle(
                              fontSize: 12, color: context.secundario)),
                      Text(
                        Sesion.primerNombre.isEmpty
                            ? 'Hola'
                            : 'Hola, ${Sesion.primerNombre}',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: context.titulo),
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 21,
                  backgroundColor: Colores.azul,
                  child: Text(Sesion.inicial,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Aviso si el podómetro no tiene permiso o no existe (RNF-04)
            if (a.podometro == EstadoSensor.sinPermiso ||
                a.podometro == EstadoSensor.noDisponible) ...[
              _AvisoPodometro(sinPermiso: a.podometro == EstadoSensor.sinPermiso),
              const SizedBox(height: 12),
            ],

            // Anillo de pasos
            Tarjeta(
              child: Row(
                children: [
                  AnilloProgreso(
                    progreso: a.progresoMeta,
                    tamano: 140,
                    centro: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.directions_walk,
                            color: Colores.azulClaro, size: 22),
                        FittedBox(
                          child: Text(Formato.miles(a.pasosHoy),
                              style: const TextStyle(
                                  fontSize: 26, fontWeight: FontWeight.w800)),
                        ),
                        Text('de ${Formato.miles(a.meta)} pasos',
                            style: TextStyle(
                                fontSize: 11, color: context.secundario)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Meta diaria',
                            style: TextStyle(
                                fontSize: 12, color: context.secundario)),
                        Text('${(a.progresoMeta * 100).round()} %',
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Colores.verde)),
                        const SizedBox(height: 8),
                        Pastilla(
                          a.acelerometro == EstadoSensor.activo
                              ? (a.activo
                                  ? 'Activo · ${a.intensidad.texto}'
                                  : 'Inactivo')
                              : 'Movimiento: --',
                          color: a.activo ? Colores.verde : Colores.gris,
                          punto: true,
                        ),
                        const SizedBox(height: 6),
                        Pastilla(
                          a.estadoPeaton == 'walking'
                              ? 'Caminando'
                              : a.estadoPeaton == 'stopped'
                                  ? 'Detenido'
                                  : 'Podómetro listo',
                          color: Colores.azulClaro,
                          icono: Icons.directions_walk,
                        ),
                        const SizedBox(height: 6),
                        Pastilla(
                          a.racha == 1 ? 'Racha: 1 día' : 'Racha: ${a.racha} días',
                          color: Colores.naranja,
                          icono: Icons.local_fire_department,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Métricas del día
            Row(
              children: [
                Expanded(
                  child: Metrica(
                    icono: Icons.route,
                    valor: Formato.distancia(a.metrosHoy),
                    titulo: 'Distancia',
                    color: Colores.verde,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Metrica(
                    icono: Icons.local_fire_department,
                    valor: a.perfil.peso > 0 ? '${a.caloriasHoy.round()}' : '--',
                    titulo: 'kcal',
                    color: Colores.naranja,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Metrica(
                    icono: Icons.timer_outlined,
                    valor: '${a.activoSegHoy ~/ 60} min',
                    titulo: 'Activo',
                  ),
                ),
              ],
            ),
            if (a.perfil.peso <= 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Guarda tu peso y altura en Perfil para calcular calorías y distancia exacta.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: context.secundario),
                ),
              ),
            const SizedBox(height: 12),

            // Gráfica semanal (RNF-03: gráficos de actividad)
            Tarjeta(
              child: Column(
                children: [
                  TituloTarjeta(
                    'Pasos de la semana',
                    derecha: Text('Prom. ${Formato.miles(promedio)}',
                        style: TextStyle(
                            fontSize: 12, color: context.secundario)),
                  ),
                  const SizedBox(height: 10),
                  GraficaBarras(
                    valores: valores,
                    etiquetas: [for (final d in dias) Formato.diaCorto(d)],
                    resaltar: 6,
                    alto: 80,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: e.enCurso ? Colores.azulClaro : Colores.verde),
                onPressed: alIniciarEntreno,
                icon: Icon(e.enCurso ? Icons.directions_run : Icons.play_arrow),
                label: Text(e.enCurso
                    ? 'Entrenamiento en curso · ${Formato.cronometro(e.tiempo)}'
                    : 'Iniciar entrenamiento'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AvisoPodometro extends StatelessWidget {
  final bool sinPermiso;

  const _AvisoPodometro({required this.sinPermiso});

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(sinPermiso ? Icons.directions_walk : Icons.sensors_off,
              color: Colores.naranja),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              sinPermiso
                  ? 'Activa el permiso de actividad física para contar tus pasos.'
                  : 'Este celular no tiene podómetro. Los pasos no se pueden contar.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (sinPermiso)
            TextButton(
              onPressed: () async {
                final ok = await PermisosServicio.solicitar(
                    context, PermisosServicio.actividad);
                if (ok) {
                  await ActividadControlador.instancia.reintentarPodometro();
                }
              },
              child: const Text('Activar'),
            ),
        ],
      ),
    );
  }
}
