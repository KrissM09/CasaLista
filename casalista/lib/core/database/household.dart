import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/inventory/data/inventory_repository.dart';
import 'database_helper.dart';

typedef RowData = Map<String, dynamic>;
String cop(int price) => NumberFormat.currency(
  locale: 'es_CO',
  symbol: r'$ ',
  decimalDigits: 0,
).format(price);
String day(DateTime date) => date.toIso8601String().substring(0, 10);
String amount(num n) => NumberFormat('0.###', 'es_CO').format(n);

class Household {
  final List<RowData> categories,
      locations,
      stock,
      products,
      lists,
      items,
      purchases;
  final Map<String, String> settings;
  const Household({
    this.categories = const [],
    this.locations = const [],
    this.stock = const [],
    this.products = const [],
    this.lists = const [],
    this.items = const [],
    this.purchases = const [],
    this.settings = const {},
  });
  String get name => settings['home'] ?? 'Mi hogar';
  Iterable<RowData> get pending => items.where((i) => remaining(i) > 0);
  List<RowData> month(String period) => purchases
      .where((p) => p['purchase_date'].startsWith(period) as bool)
      .toList();
  int get spent => sumPaid(month(day(DateTime.now()).substring(0, 7)));
  Iterable<RowData> expiring(DateTime now) {
    final limit = day(DateTime(now.year, now.month, now.day + 7));
    return stock.where(
      (i) =>
          i['expiry_date'] != null &&
          (i['expiry_date'] as String).substring(0, 10).compareTo(limit) <= 0,
    );
  }

  List<RowData> get low {
    final totals = <(int, String), num>{};
    final first = <(int, String), RowData>{};
    for (final i in stock) {
      final k = (i['product_id'] as int, i['unit'] as String);
      totals[k] = (totals[k] ?? 0) + (i['quantity'] as num);
      first[k] = i;
    }
    return [
      for (final k in totals.keys)
        if (totals[k]! <= 1) {...first[k]!, 'quantity': totals[k]},
      for (final p in products)
        if (p['preferred_location'] != null &&
            !stock.any((r) => r['product_id'] == p['id']))
          {
            'name': p['name'],
            'product_id': p['id'],
            'unit': p['default_unit'],
            'quantity': 0,
          },
    ];
  }
}

int sumPaid(Iterable<RowData> rows) =>
    rows.fold(0, (total, row) => total + (row['total_price'] as int));
double remaining(RowData row) =>
    ((row['requested_quantity'] as num) - (row['purchased_quantity'] as num))
        .clamp(0, double.infinity)
        .toDouble();
final household = FutureProvider<Household>((ref) async {
  final db = await DatabaseHelper.instance.database;
  return Household(
    categories: await db.query("categories", orderBy: "name"),
    locations: await db.query("storage_locations", orderBy: "name"),
    stock: await InventoryRepository().getInventory(),
    products: await db.query('products', orderBy: 'name'),
    lists: await db.query(
      'shopping_lists',
      where: 'deleted_at IS NULL',
      orderBy: 'id DESC',
    ),
    items: await db.rawQuery(
      'SELECT s.*,p.name FROM shopping_items s JOIN products p ON s.product_id=p.id JOIN shopping_lists l ON l.id=s.shopping_list_id WHERE l.deleted_at IS NULL ORDER BY s.id',
    ),
    purchases: await db.rawQuery(
      'SELECT r.*,p.name,c.name category,s.estimated_unit_price FROM purchase_records r JOIN products p ON p.id=r.product_id JOIN categories c ON p.category_id=c.id LEFT JOIN shopping_items s ON s.id=r.shopping_item_id ORDER BY purchase_date DESC,r.id DESC',
    ),
    settings: {
      for (final s in await db.query('settings'))
        s['key'] as String: s['value'] as String,
    },
  );
});
Future<void> preference(Database db, String key, String value) => db.insert(
  'settings',
  {'key': key, 'value': value},
  conflictAlgorithm: ConflictAlgorithm.replace,
);
String expiryLabel(String iso, DateTime today) {
  final date = DateTime.parse(iso);
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  final label = switch (days) {
    < 0 => 'Vencido',
    0 => 'Vence hoy',
    1 => 'Vence mañana',
    <= 7 => 'Vence en $days días',
    _ => 'Vence',
  };
  return '$label · ${DateFormat('dd/MM/yyyy').format(date)}';
}
