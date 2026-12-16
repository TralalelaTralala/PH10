import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'db_factory_stub.dart' if (dart.library.js_interop) 'db_factory_web.dart';

/// Singleton-обгортка над SQLite: відкриття БД і створення схеми.
class CatalogDatabase {
  CatalogDatabase._();
  static final CatalogDatabase instance = CatalogDatabase._();

  static const _name = 'catalog.db';
  static const _version = 1;

  /// Для тестів: інша фабрика (ffi) і шлях (in-memory).
  DatabaseFactory? factoryOverride;
  String? pathOverride;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<Database> _open() async {
    final factory = factoryOverride ?? platformDatabaseFactory();
    final path = pathOverride ?? p.join(await factory.getDatabasesPath(), _name);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        // Без цього SQLite не виконує FOREIGN KEY / ON DELETE CASCADE.
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: _createDB,
      ),
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Таблиця категорій
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT
      )
    ''');

    // Таблиця продуктів
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        price REAL NOT NULL CHECK (price >= 0),
        categoryId INTEGER NOT NULL,
        stock INTEGER NOT NULL CHECK (stock >= 0),
        createdAt TEXT NOT NULL,
        FOREIGN KEY (categoryId) REFERENCES categories (id)
          ON DELETE CASCADE
      )
    ''');

    // Індекс на зовнішній ключ
    await db.execute('CREATE INDEX idx_categoryId ON products (categoryId)');
  }
}
