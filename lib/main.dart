import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'controladores/sesion.dart';
import 'core/tema.dart';
import 'vistas/login_vista.dart';

/// Stepora Fit – Proyecto integrador Fitness App (UPFIM · 4TIG1).
///
/// Arquitectura en capas:
///  - core/          tema y formato
///  - datos/         modelos, SQLite y SharedPreferences
///  - servicios/     biometría, permisos, GPS y logros
///  - controladores/ lógica de sensores y entrenamiento (ChangeNotifier)
///  - vistas/        pantallas
///  - widgets/       componentes reutilizables (gráficas, mapa, tarjetas)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await TemaControlador.instancia.cargar();
  runApp(const SteporaFitApp());
}

class SteporaFitApp extends StatelessWidget {
  const SteporaFitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: TemaControlador.instancia,
      builder: (context, modo, _) => MaterialApp(
        title: 'Stepora Fit',
        debugShowCheckedModeBanner: false,
        theme: TemaApp.claro,
        darkTheme: TemaApp.oscuro,
        themeMode: modo,
        home: const LoginVista(),
      ),
    );
  }
}
