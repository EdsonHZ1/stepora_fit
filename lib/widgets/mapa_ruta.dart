import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../core/tema.dart';
import '../datos/modelos.dart';

/// Mapa interactivo de OpenStreetMap con el trazo de la ruta (RF-05).
class MapaRuta extends StatelessWidget {
  final List<PuntoRuta> ruta;
  final LatLng? posicionActual;
  final MapController? controlador;
  final double zoom;
  final bool interactivo;
  final VoidCallback? alEstarListo;

  /// Centro por defecto: UPFIM, Tepatepec, Hgo.
  static const centroDefecto = LatLng(20.2449, -99.1214);

  const MapaRuta({
    super.key,
    required this.ruta,
    this.posicionActual,
    this.controlador,
    this.zoom = 16,
    this.interactivo = true,
    this.alEstarListo,
  });

  List<LatLng> get _puntos => ruta.map((p) => LatLng(p.lat, p.lng)).toList();

  @override
  Widget build(BuildContext context) {
    final puntos = _puntos;
    final centro = posicionActual ??
        (puntos.isNotEmpty ? puntos.last : centroDefecto);

    // Si es un mapa de resumen (no interactivo), encuadra toda la ruta.
    final encuadre = !interactivo && puntos.length >= 2
        ? CameraFit.coordinates(
            coordinates: puntos,
            padding: const EdgeInsets.all(28),
            maxZoom: 18,
          )
        : null;

    return FlutterMap(
      mapController: controlador,
      options: MapOptions(
        initialCenter: centro,
        initialZoom: zoom,
        initialCameraFit: encuadre,
        onMapReady: alEstarListo,
        interactionOptions: InteractionOptions(
          flags: interactivo
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.upfim.stepora_fit',
          maxZoom: 19,
        ),
        if (puntos.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(
                points: puntos,
                strokeWidth: 10,
                color: Colores.azulClaro.withAlpha(60),
              ),
              Polyline(
                points: puntos,
                strokeWidth: 5,
                color: Colores.azulClaro,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (puntos.isNotEmpty)
              Marker(
                point: puntos.first,
                width: 22,
                height: 22,
                child: _punto(Colores.verde, 18),
              ),
            if (posicionActual != null)
              Marker(
                point: posicionActual!,
                width: 44,
                height: 44,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colores.azulClaro.withAlpha(50),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: _punto(Colores.azulClaro, 20),
                ),
              )
            else if (puntos.length >= 2)
              Marker(
                point: puntos.last,
                width: 22,
                height: 22,
                child: _punto(Colores.rojo, 18),
              ),
          ],
        ),
        const Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.all(4),
            child: Text('© OpenStreetMap',
                style: TextStyle(fontSize: 9, color: Colors.black54)),
          ),
        ),
      ],
    );
  }

  Widget _punto(Color color, double tam) => Container(
        width: tam,
        height: tam,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 4)],
        ),
      );
}
