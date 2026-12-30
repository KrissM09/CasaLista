import '../database/household.dart';

String digest(Iterable<String> entries) {
  final lines = entries.toList();
  return [
    ...lines.take(6).map((s) => s.length > 100 ? '${s.substring(0, 99)}…' : s),
    if (lines.length > 6) 'Y ${lines.length - 6} más',
  ].join('\n');
}

class AlertPlan {
  final Map<DateTime, List<String>> scheduled = {};
  final Map<String, String> current = {};
  final knownLots = <String>{};
  Set<String> get tracked => {...current.keys, ...knownLots};
  Iterable<String> fresh(Set<Object?> seen) =>
      current.keys.where((key) => !seen.contains(key));
  int idFor(DateTime date) => date.year * 10000 + date.month * 100 + date.day;
  List<DateTime> get dates =>
      (scheduled.keys.toList()..sort()).take(450).toList();
  Iterable<int> obsolete(Iterable<int> pending) =>
      pending.toSet().difference(dates.map(idFor).toSet());
  AlertPlan(Household home, DateTime now) {
    for (final r in home.low) {
      final empty = r['quantity'] == 0;
      current["stock/${r['product_id']}/${r['unit']}/$empty"] = empty
          ? "Agotado · ${r['name']}"
          : "Pocas existencias · ${r['name']}";
    }
    for (final row in home.stock) {
      final expiry = DateTime.tryParse(row['expiry_date'] ?? '');
      if (expiry == null) continue;
      final name = "${row['name']} (${row['location']})";
      final key = "lot/${row['inventory_id']}/${day(expiry)}";
      knownLots.add(key);
      for (final offset in [-7, 0, 1]) {
        final at = DateTime(expiry.year, expiry.month, expiry.day + offset, 9);
        final label = switch (offset) {
          -7 => 'Vence en 7 días',
          0 => 'Vence hoy',
          _ => 'Vencido',
        };
        if (at.isAfter(now)) {
          scheduled.putIfAbsent(at, () => []).add('$label · $name');
        } else {
          current[key] = '$name · ${expiryLabel(day(expiry), now)}';
        }
      }
    }
  }
}
