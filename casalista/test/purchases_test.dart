import 'package:casalista/core/database/household.dart';
import 'package:casalista/features/shopping/domain/money.dart';
import 'package:casalista/features/shopping/data/shopping_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

class Ledger extends Fake implements Database, Transaction {
  final tables = <String, List<RowData>>{};
  double purchased = 0;
  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction) action, {
    bool? exclusive,
  }) => action(this);
  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    final rows = tables.putIfAbsent(table, () => []);
    rows.add(values);
    return rows.length;
  }

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async {
    if (whereArgs![2] != purchased) return 0;
    purchased = values['purchased_quantity'] as double;
    return 1;
  }
}

void main() {
  test('Pesos enteros y redondeo de fracciones', () {
    expect(totalPaid(4, 1400), 5600);
    expect(totalPaid(0.5, 101), 51);
  });
  test('Rechaza cantidades y precios inválidos', () {
    for (final n in [0, -1, double.nan, double.infinity, 0.0001]) {
      expect(() => totalPaid(n, 1), throwsArgumentError);
    }
    expect(() => totalPaid(2, -1), throwsArgumentError);
  });
  final date = DateTime(2026, 12, 1);
  late Ledger db;
  setUp(() => db = Ledger());
  RowData line() => {
    'id': 1,
    'requested_quantity': 4,
    'purchased_quantity': db.purchased,
  };
  Future<void> buy(double qty, {RowData? item, int days = 1}) => record(
    db,
    product: 1,
    item: item,
    unit: 'unidades',
    price: 1400,
    quantity: qty,
    date: date,
    location: 'Nevera',
    expiry: date.add(Duration(days: days)),
  );
  test('Compra completa y rechazo de confirmación repetida', () async {
    final original = line();
    await buy(4, item: original);
    expect(remaining(line()), 0);
    await expectLater(buy(4, item: original), throwsStateError);
    expect(db.tables['inventory_items']!.single['quantity'], 4);
    expect(db.tables['purchase_records']!.single['total_price'], 5600);
  });
  test('Compra parcial y dos vencimientos independientes', () async {
    await buy(1.5, item: line());
    expect(remaining(line()), 2.5);
    await buy(2.5, item: line(), days: 3);
    final rows = db.tables['inventory_items']!;
    expect(rows.map((e) => e['expiry_date']).toSet(), hasLength(2));
    expect(remaining(line()), 0);
  });
  test('Compra adicional y gasto del período', () async {
    await buy(2);
    final h = Household(purchases: db.tables['purchase_records']!);
    expect(h.purchases.single['shopping_item_id'], isNull);
    expect(sumPaid(h.month('2026-12')), 2800);
    expect(sumPaid(h.month('2026-11')), 0);
  });
}
