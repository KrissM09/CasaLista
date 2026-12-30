import 'package:flutter_test/flutter_test.dart';
import 'package:casalista/core/database/household.dart';
import 'package:casalista/core/notifications/alert_plan.dart';

void main() {
  final now = DateTime(2026, 12, 29, 10);
  RowData lot(int id, String date, {double qty = 2}) => {
    'name': 'Leche',
    'location': 'Nevera',
    'unit': 'litros',
    'quantity': qty,
    'product_id': 1,
    'inventory_id': id,
    'expiry_date': date,
  };
  test('Agrupa lotes por fecha y cruza el año a las nueve', () {
    final plan = AlertPlan(
      Household(stock: [lot(1, '2027-01-10'), lot(2, '2027-01-10')]),
      now,
    );
    expect(plan.scheduled.keys, [
      DateTime(2027, 1, 3, 9),
      DateTime(2027, 1, 10, 9),
      DateTime(2027, 1, 11, 9),
    ]);
    expect(plan.scheduled.values.first, hasLength(2));
    expect(plan.current, isEmpty);
  });
  test('No programa fechas pasadas y detecta vencidos', () {
    final plan = AlertPlan(
      Household(stock: [lot(1, '2026-12-20'), lot(2, '2026-12-29')]),
      now,
    );
    expect(plan.scheduled.keys.single, DateTime(2026, 12, 30, 9));
    expect(plan.current.values.first, contains('Vencido'));
    expect(plan.current.values.last, contains('Vence hoy'));
  });
  test('Suma lotes, avisa al bajar y elimina avisos al retirar', () {
    final first = lot(1, '2027-01-25', qty: 1);
    expect(
      AlertPlan(Household(stock: [first, lot(2, '2027-01-30')]), now).current,
      isEmpty,
    );
    expect(
      AlertPlan(Household(stock: [first]), now).current.values.single,
      contains('Pocas'),
    );
    final empty = AlertPlan(
      const Household(
        products: [
          {
            'id': 1,
            'preferred_location': 'Nevera',
            'default_unit': 'litros',
            'name': 'Leche',
          },
        ],
      ),
      now,
    );
    expect(empty.current.values.single, contains('Agotado'));
    expect(empty.scheduled, isEmpty);
  });
  test('Reabrir no duplica avisos y retirar cancela las fechas', () {
    final h = Household(stock: [lot(1, '2027-01-10')]);
    final first = AlertPlan(h, now);
    final later = AlertPlan(h, DateTime(2027, 1, 4));
    expect(later.fresh(first.tracked), isEmpty);
    final pending = first.dates.map(first.idFor);
    expect(later.obsolete(pending), [20270103]);
    expect(AlertPlan(const Household(), now).obsolete(pending), pending);
  });
}
