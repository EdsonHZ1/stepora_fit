import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Fondo de la app: la imagen deportiva de App Inventor en modo claro y un
/// degradado azul oscuro en modo oscuro.
class Fondo extends StatelessWidget {
  final Widget child;

  const Fondo({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: context.oscuro
          ? const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colores.fondoOscuro2, Colores.fondoOscuro],
              ),
            )
          : const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/fondo.jpg'),
                fit: BoxFit.cover,
              ),
            ),
      child: child,
    );
  }
}

/// Pantalla completa con fondo, centrada y con scroll (login, registro, permisos).
class PantallaCentrada extends StatelessWidget {
  final Widget child;

  const PantallaCentrada({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Fondo(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo de Stepora Fit (en modo oscuro va sobre una pastilla blanca).
class Logo extends StatelessWidget {
  final double alto;

  const Logo({super.key, this.alto = 150});

  @override
  Widget build(BuildContext context) {
    final img = Image.asset('assets/logo.png', height: alto, fit: BoxFit.contain);
    if (!context.oscuro) return img;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: alto * 0.12, vertical: alto * 0.04),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(alto * 0.18),
      ),
      child: img,
    );
  }
}

/// Tarjeta semitransparente para agrupar contenido.
class Tarjeta extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const Tarjeta({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = Padding(padding: padding, child: child);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.tarjeta,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 6)),
        ],
      ),
      child: onTap == null
          ? contenido
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onTap,
                child: contenido,
              ),
            ),
    );
  }
}

/// Título de sección dentro de una tarjeta, con ícono opcional y algo a la derecha.
class TituloTarjeta extends StatelessWidget {
  final String texto;
  final IconData? icono;
  final Widget? derecha;

  const TituloTarjeta(this.texto, {super.key, this.icono, this.derecha});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icono != null) ...[
          Icon(icono, size: 20, color: Colores.azulClaro),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            texto,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: context.titulo,
            ),
          ),
        ),
        if (derecha != null) derecha!,
      ],
    );
  }
}

/// Etiqueta arriba de un campo de texto.
class Etiqueta extends StatelessWidget {
  final String texto;

  const Etiqueta(this.texto, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Text(texto,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
    );
  }
}

/// Pastilla de estado ("Activo · Moderada", "GPS señal buena", etc.).
class Pastilla extends StatelessWidget {
  final String texto;
  final Color color;
  final IconData? icono;
  final bool punto;

  const Pastilla(this.texto,
      {super.key, this.color = Colores.verde, this.icono, this.punto = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(context.oscuro ? 60 : 38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (punto)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

/// Cuadro pequeño con ícono, valor y título (Distancia, kcal, etc.).
class Metrica extends StatelessWidget {
  final IconData icono;
  final String valor;
  final String titulo;
  final Color color;
  final bool conFondo;

  const Metrica({
    super.key,
    required this.icono,
    required this.valor,
    required this.titulo,
    this.color = Colores.azulClaro,
    this.conFondo = true,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, color: color, size: 22),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(valor,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Text(titulo,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: context.secundario)),
      ],
    );
    if (!conFondo) return contenido;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: context.tarjeta,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: contenido,
    );
  }
}

/// Reemplaza al Notifier de App Inventor.
void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? Colores.rojo : Colores.verde,
      ),
    );
}

/// Alerta de éxito o error (huella, entrenamiento, etc.).
Future<void> mostrarAlerta(
  BuildContext context, {
  required String titulo,
  required String texto,
  bool exito = true,
  IconData? icono,
  String boton = 'Aceptar',
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Container(
        width: 84,
        height: 84,
        decoration: BoxDecoration(
          color: (exito ? Colores.verde : Colores.rojo).withAlpha(36),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icono ?? (exito ? Icons.check_circle : Icons.error_outline),
          size: 48,
          color: exito ? Colores.verde : Colores.rojo,
        ),
      ),
      title: Text(titulo, textAlign: TextAlign.center),
      content: Text(texto, textAlign: TextAlign.center),
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: exito ? Colores.verde : Colores.rojo,
              minimumSize: const Size.fromHeight(46),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: Text(boton),
          ),
        ),
      ],
    ),
  );
}
