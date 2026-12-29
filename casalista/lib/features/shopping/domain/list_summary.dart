import '../../../core/database/household.dart';
import 'money.dart';

class ListSummary {
  final RowData list;
  final List<RowData> lines;
  final int paid;
  ListSummary._(this.list, this.lines, this.paid);
  factory ListSummary(Household h, RowData list) {
    final lines = h.items
        .where((i) => i['shopping_list_id'] == list['id'])
        .toList();
    final ids = lines.map((i) => i['id']).toSet();
    return ListSummary._(
      list,
      lines,
      sumPaid(h.purchases.where((p) => ids.contains(p['shopping_item_id']))),
    );
  }
  int get done => lines.where((i) => remaining(i) == 0).length;
  bool get finished => lines.isNotEmpty && done == lines.length;
  double get progress => lines.isEmpty
      ? 0
      : lines.fold<double>(
              0,
              (sum, i) =>
                  sum + 1 - remaining(i) / (i['requested_quantity'] as num),
            ) /
            lines.length;
  int get estimate => lines.fold(
    0,
    (sum, i) =>
        sum +
        totalPaid(i['requested_quantity'], i['estimated_unit_price'] ?? 0),
  );
  bool get missing => lines.any((i) => i['estimated_unit_price'] == null);
}

List<RowData> suggestions(Household h) => h.low
    .where(
      (i) => !h.pending.any(
        (p) => p['product_id'] == i['product_id'] && p['unit'] == i['unit'],
      ),
    )
    .toList();

// Las compras se cargan de la más reciente a la más antigua.
Iterable<RowData> prices(Household h, int? id, String unit) =>
    h.purchases.where((p) => p['product_id'] == id && p['unit'] == unit);
String comparison(RowData latest, RowData prior) {
  final delta = (latest['unit_price'] as int) - (prior['unit_price'] as int);
  return "${delta == 0 ? 'Mismo precio' : '${cop(delta.abs())} ${delta > 0 ? 'más' : 'menos'}'} frente a ${cop(prior['unit_price'])} del ${prior['purchase_date']}";
}
