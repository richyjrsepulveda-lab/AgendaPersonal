import 'dart:ui';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('agenda.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const textTypeNull = 'TEXT';
    const intTypeNull = 'INTEGER';

    // Tabla de Categorías
    await db.execute('''
      CREATE TABLE categorias (
        id $idType,
        nombre $textType,
        color $intType,
        tipoRecordatorio $intType,
        intervaloMinutos $intType,
        horaEspecifica $textTypeNull,
        minutosAntes $intType
      )
    ''');

    // Tabla de Marcas
    await db.execute('''
      CREATE TABLE marcas (
        id $idType,
        titulo $textType,
        descripcion $textTypeNull,
        fechaVencimiento $textType,
        categoriaId $textType,
        prioridad $intType,
        completada $intType,
        fechaCreacion $textType,
        usarConfigPersonalizada $intType,
        tipoRecordatorioPersonal $intTypeNull,
        intervaloMinutosPersonal $intTypeNull,
        horaEspecificaPersonal $textTypeNull,
        minutosAntesPersonal $intTypeNull,
        FOREIGN KEY (categoriaId) REFERENCES categorias (id)
      )
    ''');

    // Tabla de Subtareas
    await db.execute('''
      CREATE TABLE subtareas (
        id $idType,
        marcaId $textType,
        titulo $textType,
        completada $intType,
        FOREIGN KEY (marcaId) REFERENCES marcas (id) ON DELETE CASCADE
      )
    ''');

    // Tabla de Historial
    await db.execute('''
      CREATE TABLE historial (
        id $idType,
        tipo $intType,
        fecha $textType,
        descripcion $textType,
        marcaId $textTypeNull,
        categoriaId $textTypeNull
      )
    ''');

    // Insertar categorías predeterminadas
    await _insertDefaultCategorias(db);
  }

  Future<void> _insertDefaultCategorias(Database db) async {
    final defaultCategorias = [
      Categoria(
        id: 'cat_universidad',
        nombre: 'Universidad',
        color: const Color(0xFF2196F3), // Azul
        tipoRecordatorio: TipoRecordatorio.constantemente,
        intervaloMinutos: 30,
        minutosAntes: 10,
      ),
      Categoria(
        id: 'cat_trabajo',
        nombre: 'Trabajo',
        color: const Color(0xFF4CAF50), // Verde
        tipoRecordatorio: TipoRecordatorio.constantemente,
        intervaloMinutos: 60,
        minutosAntes: 30,
      ),
      Categoria(
        id: 'cat_personal',
        nombre: 'Personal',
        color: const Color(0xFF9C27B0), // Púrpura
        tipoRecordatorio: TipoRecordatorio.unaVez,
        intervaloMinutos: 60,
        minutosAntes: 60,
      ),
      Categoria(
        id: 'cat_clases',
        nombre: 'Clases',
        color: const Color(0xFFFF9800), // Naranja
        tipoRecordatorio: TipoRecordatorio.unaVez,
        intervaloMinutos: 10,
        minutosAntes: 10,
      ),
      Categoria(
        id: 'cat_salud',
        nombre: 'Salud',
        color: const Color(0xFFE91E63), // Rosa
        tipoRecordatorio: TipoRecordatorio.constantemente,
        intervaloMinutos: 120,
        minutosAntes: 30,
      ),
    ];

    for (var categoria in defaultCategorias) {
      await db.insert('categorias', categoria.toMap());
    }
  }

  // CRUD Categorías
  Future<List<Categoria>> getCategorias() async {
    final db = await database;
    final result = await db.query('categorias', orderBy: 'nombre ASC');
    return result.map((map) => Categoria.fromMap(map)).toList();
  }

  Future<Categoria?> getCategoria(String id) async {
    final db = await database;
    final result = await db.query('categorias', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    return Categoria.fromMap(result.first);
  }

  Future<void> insertCategoria(Categoria categoria) async {
    final db = await database;
    await db.insert('categorias', categoria.toMap());
  }

  Future<void> updateCategoria(Categoria categoria) async {
    final db = await database;
    await db.update('categorias', categoria.toMap(), where: 'id = ?', whereArgs: [categoria.id]);
  }

  Future<void> deleteCategoria(String id) async {
    final db = await database;
    await db.delete('categorias', where: 'id = ?', whereArgs: [id]);
  }

  // CRUD Marcas
  Future<List<Marca>> getMarcas({bool soloActivas = false}) async {
    final db = await database;
    final result = await db.query(
      'marcas',
      where: soloActivas ? 'completada = ?' : null,
      whereArgs: soloActivas ? [0] : null,
      orderBy: 'fechaVencimiento ASC',
    );
    
    List<Marca> marcas = [];
    for (var map in result) {
      final subtareas = await getSubtareas(map['id'] as String);
      marcas.add(Marca.fromMap(map).copyWith(subtareas: subtareas));
    }
    return marcas;
  }

  Future<Marca?> getMarca(String id) async {
    final db = await database;
    final result = await db.query('marcas', where: 'id = ?', whereArgs: [id]);
    if (result.isEmpty) return null;
    final subtareas = await getSubtareas(id);
    return Marca.fromMap(result.first).copyWith(subtareas: subtareas);
  }

  Future<void> insertMarca(Marca marca) async {
    final db = await database;
    await db.insert('marcas', marca.toMap());
    
    // Insertar subtareas
    for (var subtarea in marca.subtareas) {
      await db.insert('subtareas', {
        ...subtarea.toMap(),
        'marcaId': marca.id,
      });
    }
  }

  Future<void> updateMarca(Marca marca) async {
    final db = await database;
    await db.update('marcas', marca.toMap(), where: 'id = ?', whereArgs: [marca.id]);
    
    // Actualizar subtareas
    await db.delete('subtareas', where: 'marcaId = ?', whereArgs: [marca.id]);
    for (var subtarea in marca.subtareas) {
      await db.insert('subtareas', {
        ...subtarea.toMap(),
        'marcaId': marca.id,
      });
    }
  }

  Future<void> deleteMarca(String id) async {
    final db = await database;
    await db.delete('subtareas', where: 'marcaId = ?', whereArgs: [id]);
    await db.delete('marcas', where: 'id = ?', whereArgs: [id]);
  }

  // CRUD Subtareas
  Future<List<Subtarea>> getSubtareas(String marcaId) async {
    final db = await database;
    final result = await db.query('subtareas', where: 'marcaId = ?', whereArgs: [marcaId]);
    return result.map((map) => Subtarea.fromMap(map)).toList();
  }

  // CRUD Historial
  Future<void> insertHistorial(RegistroHistorial registro) async {
    final db = await database;
    await db.insert('historial', registro.toMap());
  }

  Future<List<RegistroHistorial>> getHistorial({int? limit}) async {
    final db = await database;
    final result = await db.query(
      'historial',
      orderBy: 'fecha DESC',
      limit: limit,
    );
    return result.map((map) => RegistroHistorial.fromMap(map)).toList();
  }

  // Estadísticas
  Future<Map<String, int>> getEstadisticas() async {
    final db = await database;
    
    final totalMarcas = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM marcas'),
    ) ?? 0;
    
    final completadas = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM marcas WHERE completada = 1'),
    ) ?? 0;
    
    final pendientes = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM marcas WHERE completada = 0'),
    ) ?? 0;
    
    final vencidas = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM marcas WHERE completada = 0 AND fechaVencimiento < ?',
        [DateTime.now().toIso8601String()],
      ),
    ) ?? 0;

    return {
      'total': totalMarcas,
      'completadas': completadas,
      'pendientes': pendientes,
      'vencidas': vencidas,
    };
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}