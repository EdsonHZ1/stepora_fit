import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controladores/actividad_controlador.dart';
import '../../controladores/sesion.dart';
import '../../core/formato.dart';
import '../../core/tema.dart';
import '../../datos/base_datos.dart';
import '../../datos/modelos.dart';
import '../../datos/repo_usuarios.dart';
import '../../servicios/logros_servicio.dart';
import '../../widgets/comunes.dart';
import '../permisos_vista.dart';

/// Perfil: datos físicos, meta diaria, racha, logros, tema y permisos.
class PerfilPestana extends StatefulWidget {
  final Future<void> Function() alCerrarSesion;

  const PerfilPestana({super.key, required this.alCerrarSesion});

  @override
  State<PerfilPestana> createState() => _PerfilPestanaState();
}

class _PerfilPestanaState extends State<PerfilPestana> {
  final _a = ActividadControlador.instancia;
  final _peso = TextEditingController();
  final _altura = TextEditingController();
  final _edad = TextEditingController();
  String? _sexo;
  String _telefono = '';
  Map<String, DateTime> _logros = {};

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _peso.dispose();
    _altura.dispose();
    _edad.dispose();
    super.dispose();
  }

  String _num(double n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();

  Future<void> _cargar() async {
    final perfil = await RepoUsuarios.perfil(Sesion.correo);
    final tel = await RepoUsuarios.telefono(Sesion.correo);
    final logros = await BaseDatos.instancia.logros(Sesion.correo);
    if (!mounted) return;
    setState(() {
      if (perfil.peso > 0) _peso.text = _num(perfil.peso);
      if (perfil.altura > 0) _altura.text = _num(perfil.altura);
      if (perfil.edad > 0) _edad.text = '${perfil.edad}';
      _sexo = perfil.sexo.isEmpty ? null : perfil.sexo;
      _telefono = tel;
      _logros = logros;
    });
  }

  double? _leer(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _guardarPerfil() async {
    FocusScope.of(context).unfocus();
    final peso = _leer(_peso);
    final altura = _leer(_altura);
    final edad = int.tryParse(_edad.text.trim());
    String? error;
    if (peso == null || peso < 20 || peso > 300) {
      error = 'Escribe un peso válido (20 a 300 kg)';
    } else if (altura == null || altura < 80 || altura > 250) {
      error = 'Escribe una altura válida (80 a 250 cm)';
    } else if (edad == null || edad < 5 || edad > 110) {
      error = 'Escribe una edad válida';
    } else if (_sexo == null) {
      error = 'Selecciona tu sexo';
    }
    if (error != null) {
      mostrarMensaje(context, error, error: true);
      return;
    }
    await _a.actualizarPerfil(
        Perfil(peso: peso!, altura: altura!, edad: edad!, sexo: _sexo!));
    if (mounted) mostrarMensaje(context, 'Datos guardados');
  }

  Future<void> _editarMeta() async {
    var valor = _a.meta.toDouble();
    final nueva = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          icon: const Icon(Icons.flag, color: Colores.verde, size: 36),
          title: const Text('Meta diaria de pasos'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Formato.miles(valor),
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.w800)),
              Slider(
                value: valor,
                min: 2000,
                max: 30000,
                divisions: 56,
                label: Formato.miles(valor),
                onChanged: (v) => setD(() => valor = v),
              ),
              const Text('Se recomiendan 7,000 a 10,000 pasos al día.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, valor.round()),
                child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (nueva == null) return;
    await _a.actualizarMeta(nueva);
    final logros = await BaseDatos.instancia.logros(Sesion.correo);
    if (!mounted) return;
    setState(() => _logros = logros);
    mostrarMensaje(context, 'Meta actualizada a ${Formato.miles(nueva)} pasos');
  }

  void _verLogro(Logro l) {
    final fecha = _logros[l.id];
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Text(l.emoji, style: const TextStyle(fontSize: 48)),
        title: Text(l.titulo),
        content: Text(
          fecha == null
              ? '${l.descripcion}\n\nAún bloqueado. ¡Tú puedes!'
              : '${l.descripcion}\n\nDesbloqueado el ${fecha.day}/${fecha.month}/${fecha.year}',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_a, TemaControlador.instancia]),
      builder: (context, _) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
          // Encabezado
          Tarjeta(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colores.azul,
                  child: Text(Sesion.inicial,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(Sesion.nombre,
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: context.titulo)),
                      Text(Sesion.correo,
                          style: TextStyle(
                              fontSize: 13, color: context.secundario)),
                      if (_telefono.isNotEmpty)
                        Text('Tel. $_telefono',
                            style: TextStyle(
                                fontSize: 13, color: context.secundario)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Meta y racha
          Row(children: [
            Expanded(
              child: Tarjeta(
                onTap: _editarMeta,
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  const Icon(Icons.flag, color: Colores.verde),
                  const SizedBox(height: 4),
                  Text(Formato.miles(_a.meta),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  Text('Meta diaria · editar',
                      style:
                      TextStyle(fontSize: 11, color: context.secundario)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Tarjeta(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  const Icon(Icons.local_fire_department,
                      color: Colores.naranja),
                  const SizedBox(height: 4),
                  Text('${_a.racha}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  Text(_a.racha == 1 ? 'Día de racha' : 'Días de racha',
                      style:
                      TextStyle(fontSize: 11, color: context.secundario)),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // Logros
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TituloTarjeta(
                  'Logros',
                  icono: Icons.emoji_events_outlined,
                  derecha: Text(
                      '${_logros.length}/${LogrosServicio.lista.length}',
                      style: TextStyle(color: context.secundario)),
                ),
                const SizedBox(height: 12),
                // Wrap en lugar de GridView: cada insignia toma la altura que
                // necesite, así no se desborda aunque la letra del celular sea grande.
                LayoutBuilder(
                  builder: (context, c) {
                    const columnas = 5;
                    const espacio = 6.0;
                    final ancho =
                        (c.maxWidth - espacio * (columnas - 1)) / columnas;
                    return Wrap(
                      spacing: espacio,
                      runSpacing: 12,
                      children: [
                        for (final l in LogrosServicio.lista)
                          SizedBox(
                            width: ancho,
                            child: _Insignia(
                              logro: l,
                              desbloqueado: _logros.containsKey(l.id),
                              onTap: () => _verLogro(l),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Datos físicos
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TituloTarjeta('Mis datos', icono: Icons.monitor_weight_outlined),
                Row(children: [
                  Expanded(
                      child: _campo('Peso (kg)', _peso, '70', decimal: true)),
                  const SizedBox(width: 12),
                  Expanded(
                      child:
                      _campo('Altura (cm)', _altura, '170', decimal: true)),
                ]),
                Row(children: [
                  Expanded(child: _campo('Edad', _edad, '20')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Etiqueta('Sexo'),
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: _sexo,
                          isExpanded: true,
                          hint: const Text('Elegir',
                              overflow: TextOverflow.ellipsis),
                          items: const [
                            DropdownMenuItem(
                                value: 'Hombre', child: Text('Hombre')),
                            DropdownMenuItem(
                                value: 'Mujer', child: Text('Mujer')),
                          ],
                          onChanged: (v) => setState(() => _sexo = v),
                        ),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _guardarPerfil,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Guardar'),
                ),
                const SizedBox(height: 6),
                Text(
                  'Se usan para calcular tu largo de paso, distancia y calorías.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: context.secundario),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Apariencia
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const TituloTarjeta('Apariencia', icono: Icons.palette_outlined),
                const SizedBox(height: 12),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Claro')),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Oscuro')),
                    ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                        label: Text('Auto')),
                  ],
                  selected: {TemaControlador.instancia.value},
                  onSelectionChanged: (s) =>
                      TemaControlador.instancia.cambiar(s.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Permisos
          Tarjeta(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const PermisosVista())),
            child: Row(children: [
              const Icon(Icons.admin_panel_settings_outlined,
                  color: Colores.azulClaro),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Permisos y sensores',
                    style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              Icon(Icons.chevron_right, color: context.secundario),
            ]),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colores.rojo,
              side: const BorderSide(color: Colores.rojo, width: 1.5),
            ),
            onPressed: widget.alCerrarSesion,
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text('Stepora Fit 2.0 · UPFIM 4TIG1',
                style: TextStyle(fontSize: 11, color: context.secundario)),
          ),
        ],
      ),
    );
  }

  Widget _campo(String etiqueta, TextEditingController c, String pista,
      {bool decimal = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Etiqueta(etiqueta),
        TextField(
          controller: c,
          keyboardType: decimal
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.number,
          inputFormatters: decimal
              ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]
              : [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(hintText: pista),
        ),
      ],
    );
  }
}

class _Insignia extends StatelessWidget {
  final Logro logro;
  final bool desbloqueado;
  final VoidCallback onTap;

  const _Insignia(
      {required this.logro, required this.desbloqueado, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: desbloqueado
                  ? Colores.ambar.withAlpha(45)
                  : context.pista,
              border: Border.all(
                color: desbloqueado ? Colores.ambar : Colors.transparent,
                width: 2,
              ),
            ),
            child: desbloqueado
                ? Text(logro.emoji, style: const TextStyle(fontSize: 24))
                : Icon(Icons.lock_outline, color: context.secundario, size: 20),
          ),
          const SizedBox(height: 4),
          Text(
            logro.titulo,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            textScaler: MediaQuery.textScalerOf(context)
                .clamp(maxScaleFactor: 1.15),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: desbloqueado ? null : context.secundario,
            ),
          ),
        ],
      ),
    );
  }
}
