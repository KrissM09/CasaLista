import '../domain/list_summary.dart';

import 'package:sqflite/sqflite.dart';

import '../domain/money.dart';
import '../../../core/database/household.dart';

Future<void> record(
  Database db, {
  int? listId,
  RowData? item,
  int? product,
  String? name,
  required String unit,
  required double quantity,
  required int price,
  required DateTime date,
  required String location,
  DateTime? expiry,
}) async {
  final total = totalPaid(quantity, price);
  final now = DateTime.now().toIso8601String();
  await db.transaction((tx) async {
    final id =
        product ??
        await tx.insert('products', {
          'name': name!.trim(),
          'category_id': (await tx.query(
            'categories',
            where: 'name=?',
            whereArgs: ['Otros'],
          )).single['id'],
          'default_unit': unit,
          'has_expiry': expiry == null ? 0 : 1,
          'created_at': now,
        });
    if (listId != null) {
      if (item != null) {
        final changed = await tx.update(
          'shopping_items',
          {'requested_quantity': quantity, 'estimated_unit_price': price},
          where: 'id=? AND purchased_quantity=0 AND shopping_list_id=?',
          whereArgs: [item['id'], listId],
        );
        if (changed != 1) {
          throw StateError('El producto ya tiene compras');
        }
        return;
      }
      await tx.insert('shopping_items', {
        'shopping_list_id': listId,
        'product_id': id,
        'unit': unit,
        'requested_quantity': quantity,
        'estimated_unit_price': price,
        'created_at': now,
      });
      return;
    }
    if (item != null) {
      final bought =
          ((item['purchased_quantity'] as num) * 1000).round() +
          thousandths(quantity);
      final changed = await tx.update(
        'shopping_items',
        {'purchased_quantity': bought / 1000},
        where: 'id=? AND product_id=? AND purchased_quantity=? AND unit=?',
        whereArgs: [item['id'], id, item['purchased_quantity'], unit],
      );
      if (changed != 1) {
        throw StateError('La lista cambió');
      }
    }
    await tx.insert('purchase_records', {
      'shopping_item_id': item?['id'],
      'product_id': id,
      'quantity': quantity,
      'unit': unit,
      'unit_price': price,
      'total_price': total,
      'purchase_date': day(date),
      'created_at': now,
    });
    await tx.insert('inventory_items', {
      'product_id': id,
      'quantity': quantity,
      'unit': unit,
      'location': location,
      'expiry_date': expiry?.toIso8601String(),
      'purchase_unit_price': price,
      'purchased_at': day(date),
      'created_at': now,
    });
  });
}

Future<void> replenish(
  Database db,
  int listId,
  Household h,
  Iterable<RowData> selected,
) => db.transaction((tx) async {
  for (final row in selected) {
    final id = row['product_id'] as int;
    final unit = row['unit'] as String;
    final price = prices(h, id, unit).firstOrNull?['unit_price'];
    await tx.rawInsert(
      '''INSERT INTO shopping_items(shopping_list_id,product_id,unit,requested_quantity,estimated_unit_price,created_at)
SELECT ?,?,?,1,?,? WHERE NOT EXISTS (
SELECT 1 FROM shopping_items i JOIN shopping_lists l ON l.id=i.shopping_list_id
WHERE l.deleted_at IS NULL AND i.product_id=? AND i.unit=? AND i.purchased_quantity<i.requested_quantity)''',
      [listId, id, unit, price, DateTime.now().toIso8601String(), id, unit],
    );
  }
});
