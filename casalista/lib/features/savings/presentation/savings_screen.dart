import '../domain/spending.dart';
import 'spending_charts.dart';
import '../../shopping/domain/list_summary.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/household.dart';
import '../../../core/widgets/common.dart';

class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});
  @override
  ConsumerState<SavingsScreen> createState() => _SavingsState();
}

class _SavingsState extends ConsumerState<SavingsScreen> {
  DateTime date = DateTime.now();
  @override
  Widget build(BuildContext context) => Section('Ahorro', (h) {
    final period = day(date).substring(0, 7);
    final data = Spending(h, date, DateTime.now());
    final rows = data.rows;
    final priorById = <int, RowData>{};
    final nextRecord = <(int, String), int>{};
    for (final row in h.purchases) {
      final key = (row['product_id'] as int, row['unit'] as String);
      final newer = nextRecord[key];
      if (newer != null) {
        priorById[newer] = row;
      }
      nextRecord[key] = row['id'];
    }
    String previous(RowData row) {
      final prior = priorById[row['id']];
      return prior == null ? '' : '\n${comparison(row, prior)}';
    }

    return [
      Row(
        children: [
          IconButton(
            tooltip: 'Mes anterior',
            onPressed: () =>
                setState(() => date = DateTime(date.year, date.month - 1)),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Center(
              child: Text(
                monthName(date),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            onPressed: period == day(DateTime.now()).substring(0, 7)
                ? null
                : () => setState(
                    () => date = DateTime(date.year, date.month + 1),
                  ),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      if (period != day(DateTime.now()).substring(0, 7))
        TextButton(
          onPressed: () => setState(() => date = DateTime.now()),
          child: const Text('Volver al mes actual'),
        ),
      SpendingCard(data),
      const SizedBox(height: 14),
      SpendingCharts(data, (m) => setState(() => date = m)),
      heading('Historial de compras'),
      if (rows.isEmpty)
        panel(
          Icons.receipt_long_outlined,
          'Sin compras este mes',
          'Aquí aparecerán los pagos confirmados.',
        ),
      for (final r in rows)
        panel(
          Icons.receipt_outlined,
          "${r['name']} · ${cop(r['total_price'])}",
          "${r['purchase_date']}\n${amount(r['quantity'])} ${r['unit']} × ${cop(r['unit_price'])}${r['estimated_unit_price'] == null ? '' : '\nEstimado por unidad: ${cop(r['estimated_unit_price'])}'}${previous(r)}",
        ),
    ];
  });
}
