import 'migrations.dart';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final databasePath = path.join(databasesPath, 'casalista.db');

    return await openDatabase(
      databasePath,
      version: 4,
      onUpgrade: upgradeHousehold,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    // Tabla de categorías
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE
      )
    ''');

    // Tabla principal de productos
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        default_unit TEXT NOT NULL,
        has_expiry INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,

        FOREIGN KEY (category_id)
          REFERENCES categories(id)
      )
    ''');

    // Tabla de existencias e inventario
    await db.execute('''
      CREATE TABLE inventory_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        quantity REAL NOT NULL,
        unit TEXT NOT NULL,
        location TEXT NOT NULL,
        expiry_date TEXT,
        purchase_unit_price INTEGER,
        purchased_at TEXT,
        created_at TEXT NOT NULL,

        FOREIGN KEY (product_id)
          REFERENCES products(id)
          ON DELETE CASCADE
      )
    ''');

    // Índices para agilizar las consultas
    await db.execute('''
      CREATE INDEX idx_products_category
      ON products(category_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_inventory_product
      ON inventory_items(product_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_inventory_expiry
      ON inventory_items(expiry_date)
    ''');

    // Categorías iniciales
    final batch = db.batch();

    final categories = [
      'Frutas y verduras',
      'Carnes y pescados',
      'Lácteos',
      'Despensa y granos',
      'Limpieza y hogar',
      'Otros',
    ];

    for (final category in categories) {
      batch.insert('categories', {'name': category});
    }

    await batch.commit(noResult: true);
    await upgradeHousehold(db, 1, version);
  }
}
