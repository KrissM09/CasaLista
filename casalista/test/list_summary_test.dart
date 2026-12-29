import 'package:casalista/core/database/household.dart';
import 'package:casalista/features/shopping/domain/list_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:casalista/app/app.dart';

void main() {
  const list = {'id': 1, 'name': 'Mercado'};
  const line = {
    'id': 2,
    'name': 'Leche',
    'product_id': 5,
    'shopping_list_id': 1,
    'unit': 'litros',
    'requested_quantity': 4,
    'purchased_quantity': 1,
    'estimated_unit_price': 1400,
  };
  const h = Household(
    lists: [list],
    items: [line],
    purchases: [
      {
        'shopping_item_id': 2,
        'product_id': 5,
        'unit': 'litros',
        'unit_price': 1500,
        'total_price': 1500,
        'purchase_date': '2026-01-01',
      },
      {
        'shopping_item_id': null,
        'product_id': 5,
        'unit': 'mililitros',
        'unit_price': 1,
        'total_price': 500,
        'purchase_date': '2025-01-01',
      },
    ],
    products: [
      {
        'id': 6,
        'name': 'Sal',
        'default_unit': 'gramos',
        'preferred_location': 'Despensa',
      },
    ],
    stock: [
      {'product_id': 5, 'name': 'Leche', 'quantity': 1, 'unit': 'litros'},
      {'product_id': 7, 'name': 'Pan', 'quantity': 1, 'unit': 'unidades'},
    ],
  );
  test(
    'El gasto excluye compras adicionales y el progreso admite parciales',
    () {
      final summary = ListSummary(h, list);
      expect(summary.paid, 1500);
      expect(summary.estimate, 5600);
      expect(summary.progress, 0.25);
      expect(summary.finished, false);
    },
  );
  test('Lista vacía activa y lista cubierta finalizada', () {
    expect(ListSummary(const Household(), list).finished, false);
    expect(
      ListSummary(
        Household(
          items: [
            {...line, 'purchased_quantity': 4},
          ],
        ),
        list,
      ).finished,
      true,
    );
  });
  test('Sugerencias sin duplicados y precios comparables', () {
    expect(suggestions(h).map((i) => i['product_id']), [7, 6]);
    expect(prices(h, 5, 'litros').single['unit_price'], 1500);
  });
  testWidgets('Permite revisar y cancelar la reposición', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [household.overrideWith((_) async => h)],
        child: const CasaListaApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Activas'), findsOneWidget);
    final button = find.text('Reponer existencias (2)');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pan'));
    await tester.pumpAndSettle();
    expect(find.text('Añadir (1)'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Mercado'), findsOneWidget);
  });
}