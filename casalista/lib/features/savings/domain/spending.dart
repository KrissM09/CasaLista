import '../../../core/database/household.dart';

const months = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];
String monthName(DateTime date) => '${months[date.month - 1]} ${date.year}';

class Spending {
  final DateTime month;
  final List<RowData> rows;
  final List<({DateTime month, int total, bool recorded})> trend;
  final List<MapEntry<String, int>> categories;
  final int? previous;
  final int? cutoff;
  int get total => trend.last.total;
  int? get change =>
      previous == null || rows.isEmpty ? null : total - previous!;
  double? get percent =>
      change == null || previous == 0 ? null : change! * 100 / previous!;
  Spending._(
    this.month,
    this.rows,
    this.trend,
    this.categories,
    this.previous,
    this.cutoff,
  );
  factory Spending(Household h, DateTime selected, DateTime now) {
    final month = DateTime(selected.year, selected.month);
    final partial =
        month == DateTime(now.year, now.month) &&
        now.day < DateTime(now.year, now.month + 1, 0).day;
    final cutoff = partial ? now.day : null;
    final series = List.generate(6, (i) {
      final m = DateTime(month.year, month.month + i - 5);
      final records = h.month(day(m).substring(0, 7));
      return (month: m, total: sumPaid(records), recorded: records.isNotEmpty);
    });
    final rows = h.month(day(month).substring(0, 7));
    final prior = h
        .month(day(series[4].month).substring(0, 7))
        .where(
          (r) =>
              cutoff == null ||
              DateTime.parse(r['purchase_date']).day <= cutoff,
        );
    final sums = <String, int>{};
    for (final row in rows) {
      final key = row['category'] as String;
      sums[key] = (sums[key] ?? 0) + (row['total_price'] as int);
    }
    final categories = sums.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Spending._(
      month,
      rows,
      series,
      categories,
      prior.isEmpty ? null : sumPaid(prior),
      cutoff,
    );
  }
}
