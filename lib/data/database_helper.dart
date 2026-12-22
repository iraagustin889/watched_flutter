import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/watch_item.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'watched.db';
  static const int _dbVersion = 1;
  static const String tableWatchItems = 'watch_items';

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbFolder = await getDatabasesPath();
    final dbPath = join(dbFolder, _dbName);

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableWatchItems (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        judul TEXT NOT NULL,
        media_type TEXT NOT NULL,
        origin TEXT NOT NULL,
        genres TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL,
        season INTEGER,
        eps_sekarang INTEGER,
        eps_total INTEGER,
        durasi_menit INTEGER,
        rating REAL NOT NULL DEFAULT 0.0,
        catatan TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        poster_path TEXT,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertWatchItem(WatchItem item) async {
    final db = await database;
    return db.insert(tableWatchItems, item.toMap());
  }

  Future<List<WatchItem>> getAllWatchItems() async {
    final db = await database;
    final rows = await db.query(
      tableWatchItems,
      orderBy: 'updated_at DESC',
    );
    return rows.map((row) => WatchItem.fromMap(row)).toList();
  }

  Future<WatchItem?> getWatchItemById(int id) async {
    final db = await database;
    final rows = await db.query(
      tableWatchItems,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return WatchItem.fromMap(rows.first);
  }

  Future<int> updateWatchItem(WatchItem item) async {
    if (item.id == null) {
      throw ArgumentError('WatchItem id tidak boleh null saat update.');
    }
    final db = await database;
    return db.update(
      tableWatchItems,
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteWatchItem(int id) async {
    final db = await database;
    return db.delete(
      tableWatchItems,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
