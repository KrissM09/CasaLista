import 'package:casalista/features/inventory/data/inventory_repository.dart';
import 'package:casalista/core/database/household.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Consumo parcial y total', () {
    expect(afterConsumption(0.3, 0.1), 0.2);
    expect(afterConsumption(1, 1), 0);
  });
  test('Consumo fuera de rango', () {
    for (final n in [0, -1, 2, double.nan, double.infinity]) {
      expect(() => afterConsumption(1, n), throwsArgumentError);
    }
  });
  test('Vencimientos por día calendario', () {
    final now = DateTime(2026, 12, 31, 23);
    for (final e in {
      '2026-12-30': 'Vencido',
      '2026-12-31': 'Vence hoy',
      '2027-01-01': 'Vence mañana',
      '2027-01-07': 'Vence en 7 días',
    }.entries) {
      expect(expiryLabel(e.key, now), startsWith(e.value));
    }
    expect(
      const Household(
        stock: [
          {'expiry_date': '2027-01-08'},
          {'expiry_date': '2027-01-07'},
        ],
      ).expiring(now).length,
      1,
    );
  });
}
