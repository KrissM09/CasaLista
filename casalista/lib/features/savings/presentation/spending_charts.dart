import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/database/household.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/spending.dart';

String percent(double n) => '${NumberFormat('0.#', 'es_CO').format(n)} %';

class SpendingCard extends StatelessWidget {
  const SpendingCard(this.data, {super.key});
  final Spending data;
  @override
  Widget build(BuildContext context) {
    final diff = data.change;
    final prior = months[data.trend[4].month.month - 1].toLowerCase();
    final limit = data.cutoff == null ? '' : ' hasta el día ${data.cutoff}';
    final ratio = data.percent;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: DefaultTextStyle(
        style: Theme.of(context).textTheme.bodyMedium!
            .copyWith(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(child: Text('Total pagado en COP')),
                Icon(Icons.payments_outlined, color: AppColors.sun),
              ],
            ),
            Text(
              cop(data.total),
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const Divider(color: Colors.white30, height: 24),
            if (diff == null)
              Text(
                data.rows.isEmpty
                    ? 'Sin pagos registrados este mes.'
                    : 'Sin pagos registrados en $prior$limit para comparar.',
              )
            else ...[
              Text(
                diff == 0
                    ? 'Mismo gasto registrado'
                    : '${cop(diff.abs())} ${diff > 0 ? 'más' : 'menos'}${ratio == null ? '' : ' (${percent(ratio.abs())})'}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: AppColors.sun,
                ),
              ),
              Text('Frente a ${cop(data.previous!)} en $prior$limit'),
            ],
          ],
        ),
      ),
    );
  }
}

class SpendingCharts extends StatelessWidget {
  const SpendingCharts(this.data, this.select, {super.key});
  final Spending data;
  final ValueChanged<DateTime> select;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final max = data.trend.fold<int>(
      0,
      (best, m) => m.total > best ? m.total : best,
    );
    Widget bar(
      String title,
      String label,
      double value, {
      bool strong = false,
      VoidCallback? tap,
    }) => InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: strong ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                Text(label),
              ],
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: value,
                borderRadius: BorderRadius.circular(8),
                minHeight: 8,
                color: strong ? theme.colorScheme.primary : AppColors.sage,
                backgroundColor: theme.colorScheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Últimos seis meses', style: theme.textTheme.titleMedium),
                Text(
                  'Toca un mes para ver sus compras.',
                  style: theme.textTheme.bodySmall,
                ),
                for (final m in data.trend)
                  bar(
                    monthName(m.month),
                    m.recorded ? cop(m.total) : 'Sin registros',
                    max == 0 ? 0 : m.total / max,
                    strong: m.month == data.month,
                    tap: () => select(m.month),
                  ),
                if (data.cutoff != null)
                  Text(
                    '${monthName(data.month)} en curso. Las barras muestran los pagos acumulados de cada mes.',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        if (data.rows.isNotEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Por categoría', style: theme.textTheme.titleMedium),
                  for (final c in data.categories)
                    bar(
                      c.key,
                      data.total == 0
                          ? cop(c.value)
                          : '${cop(c.value)} · ${percent(c.value * 100 / data.total)}',
                      data.total == 0 ? 0 : c.value / data.total,
                      strong: true,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
