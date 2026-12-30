import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:casalista/core/database/household.dart';
import 'package:casalista/features/savings/domain/spending.dart';
import 'package:casalista/features/savings/presentation/spending_charts.dart';

void main() {
  final now = DateTime(2026, 1, 10);
  const h = Household(
    purchases: [
      {
        'purchase_date': '2026-01-09',
        'category': 'Frutas',
        'total_price': 100,
        'estimated_unit_price': 999,
      },
      {'purchase_date': '2026-01-07', 'category': 'Pan', 'total_price': 50},
      {'purchase_date': '2025-12-27', 'category': 'Pan', 'total_price': 900},
      {'purchase_date': '2025-12-10', 'category': 'Pan', 'total_price': 100},
      {'purchase_date': '2025-11-01', 'category': 'Pan', 'total_price': 0},
    ],
  );
  test('Compara hasta el mismo día y conserva los totales históricos', () {
    final data = Spending(h, now, now);
    expect(data.total, 150);
    expect(data.previous, 100);
    expect(data.percent, 50);
    expect(data.categories.first.key, 'Frutas');
    expect(data.trend[4].total, 1000);
    expect(data.trend.first.month, DateTime(2025, 8));
  });
  test('No calcula porcentajes sin referencia válida', () {
    final data = Spending(h, DateTime(2025, 12), now);
    expect(data.previous, 0);
    expect(data.percent, isNull);
    expect(Spending(h, DateTime(2025, 11), now).change, isNull);
    expect(Spending(const Household(), now, now).change, isNull);
  });
  testWidgets('Tocar una barra permite consultar el mes elegido', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DateTime? selected;
    final data = Spending(h, now, now);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                SpendingCard(data),
                SpendingCharts(data, (m) => selected = m),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Diciembre 2025'));
    expect(selected, DateTime(2025, 12));
    expect(find.text('Sin registros'), findsNWidgets(3));
  });
}
