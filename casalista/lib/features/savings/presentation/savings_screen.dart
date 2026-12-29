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
    final rows = h.month(period);
    String previous(RowData row) {
      final prior = prices(
        h,
        row['product_id'],
        row['unit'],
      ).skipWhile((p) => p['id'] != row['id']).skip(1).firstOrNull;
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
          Expanded(child: Center(child: Text(period))),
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
      panel(Icons.payments_outlined, cop(sumPaid(rows)), 'Total pagado en COP'),
      if (rows.isNotEmpty) heading('Por categoría'),
      for (final c in rows.map((r) => r['category']).toSet())
        panel(
          Icons.category_outlined,
          c,
          cop(sumPaid(rows.where((r) => r['category'] == c))),
        ),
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
