import 'package:sqflite/sqflite.dart';

Future<void> upgradeHousehold(
  Database db,
  int oldVersion,
  int newVersion,
) async {
  if (oldVersion < 2 && newVersion >= 2) {
    for (final sql in [
      'CREATE TABLE settings(key TEXT PRIMARY KEY NOT NULL,value TEXT NOT NULL)',
      'CREATE TABLE shopping_lists(id INTEGER PRIMARY KEY,name TEXT NOT NULL,created_at TEXT NOT NULL)',
      '''CREATE TABLE shopping_items(id INTEGER PRIMARY KEY,
 shopping_list_id INTEGER NOT NULL REFERENCES shopping_lists(id),
 product_id INTEGER NOT NULL REFERENCES products(id),
 requested_quantity REAL NOT NULL CHECK(requested_quantity>0),
 purchased_quantity REAL NOT NULL DEFAULT 0 CHECK(purchased_quantity>=0),
 unit TEXT NOT NULL, estimated_unit_price INTEGER CHECK(estimated_unit_price>=0),
 created_at TEXT NOT NULL)''',
      '''CREATE TABLE purchase_records(id INTEGER PRIMARY KEY,
 product_id INTEGER NOT NULL REFERENCES products(id),
 shopping_item_id INTEGER REFERENCES shopping_items(id),
 quantity REAL NOT NULL CHECK(quantity>0),unit TEXT NOT NULL,
 unit_price INTEGER NOT NULL CHECK(unit_price>=0),
 total_price INTEGER NOT NULL CHECK(total_price>=0),
 purchase_date TEXT NOT NULL,created_at TEXT NOT NULL)''',
      'CREATE INDEX purchases_by_date ON purchase_records(purchase_date)',
    ]) {
      await db.execute(sql);
    }
  }
  if (oldVersion < 3 && newVersion >= 3) {
    await db.execute(
      'CREATE TABLE storage_locations(id INTEGER PRIMARY KEY, name TEXT NOT NULL UNIQUE)',
    );
    for (final name in [
      'Nevera',
      'Congelador',
      'Despensa',
      'Frutero',
      'Baño',
      'Lavandería',
      'Otros',
    ]) {
      await db.insert('storage_locations', {'name': name});
    }
    await db.execute(
      'INSERT OR IGNORE INTO storage_locations(name) SELECT DISTINCT location FROM inventory_items',
    );
    await db.execute(
      'ALTER TABLE products ADD COLUMN preferred_location TEXT REFERENCES storage_locations(name) ON UPDATE CASCADE ON DELETE SET NULL',
    );
    await db.execute(
      'UPDATE products SET preferred_location=(SELECT location FROM inventory_items WHERE product_id=products.id ORDER BY id DESC LIMIT 1)',
    );
    for (final event in ['INSERT', 'UPDATE OF location']) {
      final trigger = event.split(' ').first;
      await db.execute(
        '''CREATE TRIGGER remember_$trigger AFTER $event ON inventory_items
BEGIN UPDATE products SET preferred_location=NEW.location WHERE id=NEW.product_id; END''',
      );
    }
  }
  if (oldVersion < 4 && newVersion >= 4) {
    await db.execute('ALTER TABLE shopping_lists ADD COLUMN deleted_at TEXT');
  }
}
