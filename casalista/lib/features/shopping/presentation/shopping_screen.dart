import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/household.dart';
import '../../../core/widgets/common.dart';
import '../data/shopping_repository.dart';
import '../domain/money.dart';

import '../domain/list_summary.dart';

class ShoppingScreen extends ConsumerWidget {
  const ShoppingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Section('Compras', (h) {
    final lists = h.lists.map((l) => ListSummary(h, l)).toList();
    final options = suggestions(h);
    Widget card(ListSummary summary) {
      final list = summary.list;
      final id = list['id'] as int;
      final lines = summary.lines;
      final done = summary.done;
      final finished = summary.finished;
      final percent = (summary.progress * 100).floor();
      Widget money(String label, int value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          Text(
            cop(value),
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      );
      Widget line(RowData i) {
        final complete = remaining(i) == 0;
        final bought = i['purchased_quantity'] as num;
        final price = i['estimated_unit_price'];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            complete ? Icons.check_circle : Icons.add_shopping_cart_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(
            i['name'],
            style: TextStyle(
              decoration: complete ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            "${amount(bought)} de ${amount(i['requested_quantity'])} ${i['unit']} · ${complete
                ? 'Comprado'
                : bought == 0
                ? 'Pendiente'
                : 'Parcial'}\n${price == null ? 'Sin estimación' : 'Estimado por unidad: ${cop(price)}'}",
          ),
          onTap: complete ? null : () => entry(context, ref, h, item: i),
          trailing: bought != 0
              ? null
              : PopupMenuButton<String>(
                  tooltip: 'Editar producto pendiente',
                  onSelected: (v) async {
                    if (v == 'edit') {
                      await entry(context, ref, h, listId: id, item: i);
                    } else if (await confirm(
                          context,
                          '¿Quitar ${i['name']}?',
                          'Se retirará solo de esta lista.',
                        ) &&
                        context.mounted) {
                      await save(
                        context,
                        ref,
                        (db) => db.delete(
                          'shopping_items',
                          where: 'id=? AND purchased_quantity=0',
                          whereArgs: [i['id']],
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Editar cantidad y precio'),
                    ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text('Quitar de la lista'),
                    ),
                  ],
                ),
        );
      }

      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      list['name'],
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Opciones de lista',
                    onSelected: (v) async {
                      if (v == 'name') {
                        final name = await askName(
                          context,
                          'Renombrar lista',
                          initial: list['name'],
                        );
                        if (name != null && context.mounted) {
                          await save(
                            context,
                            ref,
                            (db) => db.update(
                              'shopping_lists',
                              {'name': name},
                              where: 'id=?',
                              whereArgs: [id],
                            ),
                          );
                        }
                      } else if (await confirm(
                            context,
                            "¿Eliminar ${list['name']}?",
                            'Se quitarán la lista y sus pendientes. Los gastos y el inventario se conservan.',
                          ) &&
                          context.mounted) {
                        await save(
                          context,
                          ref,
                          (db) => db.update(
                            'shopping_lists',
                            {'deleted_at': DateTime.now().toIso8601String()},
                            where: 'id=?',
                            whereArgs: [id],
                          ),
                        );
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'name',
                        child: Text('Renombrar lista'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Eliminar lista'),
                      ),
                    ],
                  ),
                ],
              ),
              Text('$done de ${lines.length} completos · $percent %'),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: summary.progress.clamp(0, 1),
                minHeight: 7,
                borderRadius: BorderRadius.circular(8),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 24,
                runSpacing: 6,
                children: [
                  money(
                    summary.missing ? 'Estimado parcial' : 'Estimado',
                    summary.estimate,
                  ),
                  money('Pagado', summary.paid),
                ],
              ),
              if (summary.missing) const Text('Faltan precios estimados.'),
              if (!summary.missing && summary.paid > summary.estimate)
                Text(
                  '${cop(summary.paid - summary.estimate)} sobre el presupuesto',
                ),
              const Divider(height: 24),
              for (final i in lines.where((i) => remaining(i) > 0)) line(i),
              if (done > 0)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('Comprados ($done)'),
                  children: [
                    for (final i in lines.where((i) => remaining(i) == 0))
                      line(i),
                  ],
                ),
              TextButton.icon(
                onPressed: () => entry(context, ref, h, listId: id),
                icon: const Icon(Icons.add),
                label: Text(
                  finished
                      ? 'Reabrir añadiendo un producto'
                      : 'Añadir a la lista',
                ),
              ),
              if (options.isNotEmpty && !finished)
                OutlinedButton.icon(
                  onPressed: () => restock(context, ref, h, id, options),
                  icon: const Icon(Icons.kitchen_outlined),
                  label: Text('Reponer existencias (${options.length})'),
                ),
            ],
          ),
        ),
      );
    }

    return [
      FilledButton.icon(
        onPressed: () => newList(context, ref),
        icon: const Icon(Icons.playlist_add),
        label: const Text('Nueva lista'),
      ),
      TextButton.icon(
        onPressed: () => entry(context, ref, h),
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Compra adicional'),
      ),
      if (lists.isEmpty)
        panel(
          Icons.shopping_cart_outlined,
          'Sin listas',
          'Crea una lista para organizar tu próxima compra.',
        ),
      for (final finished in [false, true])
        if (lists.any((l) => l.finished == finished)) ...[
          heading(finished ? 'Finalizadas' : 'Activas'),
          for (final l in lists.where((l) => l.finished == finished)) card(l),
        ],
    ];
  });
}

Future<bool> confirm(BuildContext context, String title, String detail) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> restock(
  BuildContext context,
  WidgetRef ref,
  Household h,
  int id,
  List<RowData> options,
) async {
  final selected = options.toSet();
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        scrollable: true,
        title: const Text('Reponer existencias'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Se añadirá 1 de cada unidad seleccionada. Puedes ajustar la cantidad en la lista.',
            ),
            for (final r in options)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: selected.contains(r),
                onChanged: (v) => set(() {
                  if (v == true) {
                    selected.add(r);
                  } else {
                    selected.remove(r);
                  }
                }),
                title: Text(r['name']),
                subtitle: Text("Quedan ${amount(r['quantity'])} ${r['unit']}"),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: selected.isEmpty ? null : () => Navigator.pop(c, true),
            child: Text('Añadir (${selected.length})'),
          ),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) {
    await save(context, ref, (db) => replenish(db, id, h, selected));
  }
}

Future<void> entry(
  BuildContext context,
  WidgetRef ref,
  Household h, {
  int? listId,
  RowData? item,
}) async {
  final plan = listId != null;
  int? id = item?['product_id'];
  String name = '', unit = item?['unit'] ?? 'unidades';
  String preferred() =>
      h.products
          .where((p) => p['id'] == id)
          .firstOrNull?['preferred_location'] ??
      'Despensa';
  var location = preferred();
  var raw = item == null ? '' : remaining(item).toStringAsFixed(3);
  final editing = plan && item != null;
  var priceText = editing ? item['estimated_unit_price']?.toString() ?? '' : '';
  var revision = 0;
  var date = DateTime.now();
  DateTime? expiry;
  bool busy = false;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (c) => StatefulBuilder(
      builder: (c, set) {
        final history = prices(h, id, unit).take(2).toList();
        final quantity = double.tryParse(raw.replaceAll(',', '.')) ?? 0;
        final price = int.tryParse(priceText);
        int? total;
        if (price != null) {
          try {
            total = totalPaid(quantity, price);
          } on ArgumentError {
            total = null;
          }
        }
        final valid = total != null && (id != null || name.isNotEmpty);
        Widget choice(
          String label,
          String current,
          List<String> values,
          ValueChanged<String> update,
        ) => DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: current,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final v in values.toSet())
              DropdownMenuItem(value: v, child: Text(v)),
          ],
          onChanged: (v) => set(() => update(v!)),
        );
        return PopScope(
          canPop: !busy,
          child: AlertDialog(
            scrollable: true,
            title: Text(
              editing
                  ? 'Editar pendiente'
                  : plan
                  ? 'Añadir a la lista'
                  : item?['name'] ?? 'Compra adicional',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (item == null) ...[
                  DropdownButtonFormField<int>(
                    initialValue: id ?? 0,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('Producto nuevo'),
                      ),
                      for (final p in h.products)
                        DropdownMenuItem(
                          value: p['id'],
                          child: Text(p['name']),
                        ),
                    ],
                    onChanged: (v) => set(() {
                      priceText = "";
                      revision++;
                      id = v == 0 ? null : v;
                      location = preferred();
                      unit =
                          h.products
                              .where((p) => p['id'] == id)
                              .firstOrNull?['default_unit'] ??
                          'unidades';
                    }),
                  ),
                  if (id == null)
                    TextFormField(
                      initialValue: name,
                      decoration: const InputDecoration(
                        labelText: 'Nombre · Otros',
                      ),
                      onChanged: (v) => set(() => name = v.trim()),
                    ),
                  KeyedSubtree(
                    key: ValueKey(id),
                    child: choice(
                      'Unidad',
                      unit,
                      [
                        unit,
                        'unidades',
                        'gramos',
                        'kilogramos',
                        'mililitros',
                        'litros',
                      ],
                      (v) {
                        unit = v;
                        priceText = "";
                        revision++;
                      },
                    ),
                  ),
                ] else
                  Text(
                    "Solicitado: ${amount(item['requested_quantity'])} $unit\nPendiente: ${amount(remaining(item))}",
                  ),
                TextFormField(
                  initialValue: raw,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: plan ? 'Cantidad deseada' : 'Cantidad comprada',
                    helperText: 'Hasta 3 decimales',
                  ),
                  onChanged: (v) => set(() => raw = v.trim()),
                ),
                TextFormField(
                  key: ValueKey('price$revision'),
                  initialValue: priceText,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: plan
                        ? 'Estimado por unidad'
                        : 'Precio real por unidad',
                    suffixText: 'COP',
                  ),
                  onChanged: (v) => set(() => priceText = v.trim()),
                ),
                if (history.isNotEmpty) ...[
                  TextButton.icon(
                    onPressed: () => set(() {
                      priceText = history.first['unit_price'].toString();
                      revision++;
                    }),
                    icon: const Icon(Icons.history),
                    label: Text(
                      "Usar último precio: ${cop(history.first['unit_price'])} · ${history.first['purchase_date']}",
                    ),
                  ),
                  if (history.length == 2)
                    Text(comparison(history.first, history.last)),
                ],
                if (total != null) Text('Total: ${cop(total)}'),
                if (!plan) ...[
                  KeyedSubtree(
                    key: ValueKey('location$id'),
                    child: choice('Ubicación', location, [
                      location,
                      for (final l in h.locations) l['name'] as String,
                    ], (v) => location = v),
                  ),
                  for (final purchase in [true, false])
                    OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: c,
                          firstDate: purchase ? DateTime(1900) : date,
                          lastDate: purchase ? DateTime.now() : DateTime(2100),
                          initialDate: purchase ? date : expiry ?? date,
                        );
                        if (picked != null && c.mounted) {
                          set(() {
                            if (purchase) {
                              date = picked;
                              if (expiry?.isBefore(date) == true) {
                                expiry = null;
                              }
                            } else {
                              expiry = picked;
                            }
                          });
                        }
                      },
                      child: Text(
                        purchase
                            ? 'Compra: ${day(date)}'
                            : expiry == null
                            ? 'Añadir vencimiento'
                            : 'Vence: ${day(expiry!)}',
                      ),
                    ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(c),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: !valid || busy
                    ? null
                    : () async {
                        if (busy) return;
                        set(() => busy = true);
                        final ok = await save(
                          context,
                          ref,
                          (db) => record(
                            db,
                            listId: listId,
                            item: item,
                            product: id,
                            name: name,
                            unit: unit,
                            quantity: quantity,
                            price: price!,
                            date: date,
                            location: location,
                            expiry: expiry,
                          ),
                        );
                        if (!c.mounted) return;
                        if (ok) {
                          Navigator.pop(c);
                        } else {
                          set(() => busy = false);
                        }
                      },
                child: Text(plan ? 'Guardar' : 'Confirmar'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
