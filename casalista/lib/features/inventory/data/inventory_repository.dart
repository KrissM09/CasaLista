import '../../../core/database/database_helper.dart';

class InventoryRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Consultar categorías
  Future<List<Map<String, dynamic>>> getCategories() async {
    final db = await _databaseHelper.database;

    return await db.query('categories', orderBy: 'name ASC');
  }

  // Registrar un producto y su existencia inicial
  Future<List<String>> locations() async {
    final db = await _databaseHelper.database;
    return (await db.query(
      'storage_locations',
      orderBy: 'name',
    )).map((r) => r['name'] as String).toList();
  }

  Future<int> saveProduct({
    Map<String, dynamic>? existing,
    required String name,
    required int categoryId,
    required String unit,
    required double quantity,
    required String location,
    DateTime? expiryDate,
    int? purchaseUnitPrice,
  }) async {
    final db = await _databaseHelper.database;

    return await db.transaction((txn) async {
      if (existing != null) {
        final id = existing['product_id'] as int;
        await txn.update(
          'products',
          {
            'name': name.trim(),
            'category_id': categoryId,
            'default_unit': unit,
          },
          where: 'id=?',
          whereArgs: [id],
        );
        final count = await txn.update(
          'inventory_items',
          {
            'quantity': quantity,
            'unit': unit,
            'location': location,
            'expiry_date': expiryDate?.toIso8601String(),
            'purchase_unit_price': purchaseUnitPrice,
          },
          where: 'id=? AND product_id=?',
          whereArgs: [existing['inventory_id'], id],
        );
        if (count != 1) {
          throw StateError('Lote no disponible');
        }
        return id;
      }
      final productId = await txn.insert('products', {
        'name': name.trim(),
        'category_id': categoryId,
        'default_unit': unit,
        'has_expiry': expiryDate != null ? 1 : 0,
        'created_at': DateTime.now().toIso8601String(),
      });

      await txn.insert('inventory_items', {
        'product_id': productId,
        'quantity': quantity,
        'unit': unit,
        'location': location,
        'expiry_date': expiryDate?.toIso8601String(),
        'purchase_unit_price': purchaseUnitPrice,
        'purchased_at': purchaseUnitPrice != null
            ? DateTime.now().toIso8601String()
            : null,
        'created_at': DateTime.now().toIso8601String(),
      });

      return productId;
    });
  }

  // Consultar inventario completo
  Future<List<Map<String, dynamic>>> getInventory() async {
    final db = await _databaseHelper.database;

    return await db.rawQuery('''
      SELECT
        inventory_items.id AS inventory_id,
        inventory_items.product_id,
        products.name,
        products.category_id,
        categories.name AS category,
        inventory_items.quantity,
        inventory_items.unit,
        inventory_items.location,
        inventory_items.expiry_date,
        inventory_items.purchase_unit_price,
        inventory_items.created_at
      FROM inventory_items
      INNER JOIN products
        ON products.id = inventory_items.product_id
      INNER JOIN categories
        ON categories.id = products.category_id
      ORDER BY products.name ASC
    ''');
  }

  Future<void> consume(int id, num current, num quantity) async {
    final left = afterConsumption(current, quantity);
    final db = await _databaseHelper.database;
    const where = 'id=? AND quantity=?';
    final args = [id, current];
    final changed = left == 0
        ? await db.delete('inventory_items', where: where, whereArgs: args)
        : await db.update(
            'inventory_items',
            {'quantity': left},
            where: where,
            whereArgs: args,
          );
    if (changed != 1) {
      throw StateError('El lote cambió');
    }
  }
}

double afterConsumption(num current, num quantity) {
  if (!quantity.isFinite || quantity <= 0 || quantity > current) {
    throw ArgumentError('Cantidad inválida');
  }
  return double.parse((current - quantity).toStringAsPrecision(15));
}
