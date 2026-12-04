import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/formato.dart';
import 'modelos.dart';

/// Base de datos local SQLite (RF-06: persistencia de sesión).
///
/// Tablas:
///  - entrenamientos: historial de carreras/caminatas con su ruta GPS
///  - pasos_diarios:  pasos y tiempo activo por día (gráficas, racha)
///  - logros:         insignias desbloqueadas
class BaseDatos {
  BaseDatos._();
  static final BaseDatos instancia = BaseDatos._();

  Database? _db;

  Future<Database> get db async {
    final actual = _db;
    if (actual != null) return actual;
    final ruta = p.join(await getDatabasesPath(), 'stepora_fit.db');
    final nueva = await openDatabase(
      ruta,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE entrenamientos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            usuario TEXT NOT NULL,
            inicio INTEGER NOT NULL,
            duracion INTEGER NOT NULL,
            distancia REAL NOT NULL,
            pasos INTEGER NOT NULL,
            calorias REAL NOT NULL,
            velocidad REAL NOT NULL,
            ruta TEXT NOT NULL
          )''');
        await db.execute('''
          CREATE TABLE pasos_diarios(
            usuario TEXT NOT NULL,
            fecha TEXT NOT NULL,
            pasos INTEGER NOT NULL DEFAULT 0,
            activo_seg INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY(usuario, fecha)
          )''');
        await db.execute('''
          CREATE TABLE logros(
            usuario TEXT NOT NULL,
            id TEXT NOT NULL,
            fecha INTEGER NOT NULL,
            PRIMARY KEY(usuario, id)
          )''');
        await db.execute(
            'CREATE INDEX idx_entrenamientos_usuario ON entrenamientos(usuario, inicio)');
      },
    );
    _db = nueva;
    return nueva;
  }

  // ---------------- Entrenamientos ----------------

  Future<int> guardarEntrenamiento(Entrenamiento e) async {
    final d = await db;
    return d.insert('entrenamientos', e.aFila());
  }

  Future<void> borrarEntrenamiento(int id) async {
    final d = await db;
    await d.delete('entrenamientos', where: 'id = ?', whereArgs: [id]);
  }

  /// Entrenamientos desde una fecha (o todos si [desde] es null), del más nuevo al más viejo.
  Future<List<Entrenamiento>> entrenamientos(String usuario,
      {DateTime? desde}) async {
    final d = await db;
    final filas = await d.query(
      'entrenamientos',
      where: desde == null ? 'usuario = ?' : 'usuario = ? AND inicio >= ?',
      whereArgs:
          desde == null ? [usuario] : [usuario, desde.millisecondsSinceEpoch],
      orderBy: 'inicio DESC',
    );
    return filas.map(Entrenamiento.deFila).toList();
  }

  // ---------------- Pasos diarios ----------------

  Future<void> guardarDia(
      String usuario, String fecha, int pasos, int activoSeg) async {
    final d = await db;
    await d.insert(
      'pasos_diarios',
      {
        'usuario': usuario,
        'fecha': fecha,
        'pasos': pasos,
        'activo_seg': activoSeg,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DiaActividad?> dia(String usuario, String fecha) async {
    final d = await db;
    final filas = await d.query('pasos_diarios',
        where: 'usuario = ? AND fecha = ?', whereArgs: [usuario, fecha]);
    if (filas.isEmpty) return null;
    final f = filas.first;
    return DiaActividad(f['fecha'] as String, f['pasos'] as int,
        f['activo_seg'] as int);
  }

  /// Mapa fecha -> pasos de los últimos [dias] días (incluye hoy).
  Future<Map<String, DiaActividad>> ultimosDias(String usuario, int dias) async {
    final d = await db;
    final desde = Formato.claveDia(
        DateTime.now().subtract(Duration(days: dias - 1)));
    final filas = await d.query('pasos_diarios',
        where: 'usuario = ? AND fecha >= ?', whereArgs: [usuario, desde]);
    return {
      for (final f in filas)
        f['fecha'] as String: DiaActividad(
            f['fecha'] as String, f['pasos'] as int, f['activo_seg'] as int)
    };
  }

  Future<List<DiaActividad>> todosLosDias(String usuario) async {
    final d = await db;
    final filas = await d.query('pasos_diarios',
        where: 'usuario = ?', whereArgs: [usuario], orderBy: 'fecha DESC');
    return filas
        .map((f) => DiaActividad(
            f['fecha'] as String, f['pasos'] as int, f['activo_seg'] as int))
        .toList();
  }

  // ---------------- Logros ----------------

  Future<Map<String, DateTime>> logros(String usuario) async {
    final d = await db;
    final filas =
        await d.query('logros', where: 'usuario = ?', whereArgs: [usuario]);
    return {
      for (final f in filas)
        f['id'] as String: DateTime.fromMillisecondsSinceEpoch(f['fecha'] as int)
    };
  }

  Future<void> desbloquearLogro(String usuario, String id) async {
    final d = await db;
    await d.insert(
      'logros',
      {
        'usuario': usuario,
        'id': id,
        'fecha': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }
}
