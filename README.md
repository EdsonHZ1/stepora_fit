# Stepora Fit 2.0 — Fitness App con Sensores y GPS

Proyecto integrador (Parcial 3) · Desarrollo de Aplicaciones Móviles · UPFIM 4TIG1
Migrada desde App Inventor (proyecto "Deporte") a Flutter.

## Abrir en Android Studio
1. Descomprime el zip y abre la carpeta `stepora_fit` con *File → Open*.
2. Da clic en **Pub get** (o en la terminal: `flutter pub get`).
3. Conecta un **celular físico** (el emulador no tiene huella, podómetro ni giroscopio reales) y dale **Run ▶**.

Si Android Studio marca algún error en la carpeta `android`, en la terminal del proyecto corre:

    flutter create --platforms=android .

Ese comando completa lo que falte sin borrar tu código de `lib/`.

## Cómo cumple la lista de cotejo
| # | Criterio | Dónde está |
|---|----------|-----------|
| 1 | Huella dactilar (RF-01) | `servicios/biometria_servicio.dart`, `vistas/login_vista.dart` – huella obligatoria tras la contraseña, alertas de éxito/fallo |
| 2 | Podómetro (RF-02) | `controladores/actividad_controlador.dart` (STEP_COUNTER) – pasos del día y de cada entrenamiento |
| 3 | Giroscopio (RF-04) | `actividad_controlador.dart` + `vistas/pestanas/sensores_pestana.dart` – velocidad angular, inclinación, giros |
| 4 | Acelerómetro (RF-03) | `actividad_controlador.dart` – intensidad, activo/inactivo, ritmo de zancada, gráfica X/Y/Z |
| 5 | GPS y mapa (RF-05) | `controladores/entrenamiento_controlador.dart`, `widgets/mapa_ruta.dart` – ruta en mapa OpenStreetMap, distancia, velocidad, ritmo |
| 6 | Permisos (RNF-02) | `servicios/permisos_servicio.dart`, `vistas/permisos_vista.dart` – diálogo explicativo antes de cada permiso |
| 7 | Persistencia (RF-06) | `datos/base_datos.dart` (SQLite) – historial, pasos diarios, logros |
| 8 | UI/UX y dashboard (RNF-03) | `vistas/pestanas/inicio_pestana.dart` – métricas en vivo, gráficas, modo claro/oscuro |
| 9 | Optimización (RNF-01) | `vistas/principal_vista.dart` (ciclo de vida) – sensores se cancelan en onPause/dispose; UI máx. cada 100 ms |
| — | Robustez (RNF-04) | Cada sensor tiene estado "No disponible" y la app sigue funcionando |

## Estructura (capas)
```
lib/
├── main.dart
├── core/           tema (claro/oscuro) y formato
├── datos/          modelos, SQLite, SharedPreferences
├── servicios/      biometría, permisos, GPS, logros
├── controladores/  sesión, actividad (sensores), entrenamiento
├── vistas/         login, registro, permisos, principal, detalle y pestanas/
└── widgets/        tarjetas, gráficas, mapa
```

## Extras
- Metas diarias editables, racha de días y 10 logros (insignias).
- Modo claro, oscuro o automático.
- El mapa necesita internet para descargar las calles (OpenStreetMap, sin clave de API).
