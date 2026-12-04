# Stepora Fit — Fitness App con Sensores y GPS

Proyecto integrador (Parcial 3) · Desarrollo de Aplicaciones Móviles · UPFIM · 4TIG1
Autor: Edson Asjaney Hernández Zamorano

Aplicación móvil en Flutter para registrar actividad física usando los sensores del celular: huella digital, podómetro, acelerómetro, giroscopio y GPS con mapa en tiempo real. Es la versión en Flutter de la app "Deporte" que se hizo originalmente en App Inventor.

## Funciones principales
- Inicio de sesión con contraseña y verificación obligatoria con huella digital.
- Conteo de pasos del día y de cada entrenamiento.
- Clasificación de la intensidad del movimiento con el acelerómetro (ejes X, Y, Z).
- Velocidad angular, inclinación y giros con el giroscopio.
- Entrenamientos con GPS: ruta en mapa, distancia, velocidad y ritmo.
- Historial de entrenamientos guardado en el celular (SQLite).
- Metas diarias, racha, logros y modo claro/oscuro.

## Cómo ejecutarlo
```
git clone https://github.com/EdsonHZ1/stepora_fit.git
cd stepora_fit
flutter pub get
flutter run
```
Se recomienda un celular físico con Android 7.0 o superior, porque el emulador no tiene huella, podómetro ni giroscopio reales.

## Cumplimiento de la lista de cotejo
| # | Criterio | Dónde está |
|---|----------|-----------|
| 1 | Huella dactilar (RF-01) | `servicios/biometria_servicio.dart`, `vistas/login_vista.dart` |
| 2 | Podómetro (RF-02) | `controladores/actividad_controlador.dart` |
| 3 | Giroscopio (RF-04) | `controladores/actividad_controlador.dart`, `vistas/pestanas/sensores_pestana.dart` |
| 4 | Acelerómetro (RF-03) | `controladores/actividad_controlador.dart` |
| 5 | GPS y mapa (RF-05) | `controladores/entrenamiento_controlador.dart`, `widgets/mapa_ruta.dart` |
| 6 | Permisos (RNF-02) | `servicios/permisos_servicio.dart`, `vistas/permisos_vista.dart` |
| 7 | Persistencia (RF-06) | `datos/base_datos.dart` |
| 8 | UI/UX y dashboard (RNF-03) | `vistas/pestanas/inicio_pestana.dart` |
| 9 | Optimización (RNF-01) | `vistas/principal_vista.dart` |
| — | Robustez (RNF-04) | Estado "No disponible" en cada sensor |

## Estructura
```
lib/
├── core/           tema y formato
├── datos/          modelos, SQLite y SharedPreferences
├── servicios/      biometría, permisos, GPS y logros
├── controladores/  sesión, sensores y entrenamiento
├── vistas/         pantallas
└── widgets/        componentes reutilizables
```

## Tecnologías
Flutter 3.47 · Dart · local_auth · pedometer · sensors_plus · geolocator · flutter_map (OpenStreetMap) · sqflite · shared_preferences