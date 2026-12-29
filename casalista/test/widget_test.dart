import 'package:casalista/app/app.dart';
import 'package:casalista/core/database/household.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final mode in ['light', 'dark']) {
    testWidgets('Recorrido en modo $mode', (tester) async {
      tester.view.physicalSize = const Size(390, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            household.overrideWith(
              (_) async =>
                  Household(settings: {'home': 'Cedro', 'theme': mode}),
            ),
          ],
          child: const CasaListaApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('¡Hola, Cedro!'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(NavigationBar))).brightness.name,
        mode,
      );
      for (final label in ['Inventario', 'Compras', 'Ahorro', 'Ajustes']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(find.text(label), findsNWidgets(2));
      }
      expect(find.text('Cedro'), findsOneWidget);
    });
  }
}
