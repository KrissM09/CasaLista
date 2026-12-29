import 'add_product_screen.dart';
import '../data/inventory_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/household.dart';
import '../../../core/widgets/common.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});
  @override
  ConsumerState<InventoryScreen> createState() => _InventoryState();
}

class _InventoryState extends ConsumerState<InventoryScreen> {
  String query = '', category = '', location = '';
  Widget filter(
    String title,
    String key,
    String selected,
    Household h,
    ValueChanged<String> change,
  ) => DropdownButton<String>(
    isExpanded: true,
    value: selected,
    items: [
      DropdownMenuItem(value: '', child: Text(title)),
      for (final v in h.stock.map((i) => i[key] as String).toSet())
        DropdownMenuItem(
          value: v,
          child: Text(v, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: (v) => setState(() => change(v!)),
  );
  @override
  Widget build(BuildContext context) => Section('Inventario', (h) {
    if (!h.stock.any((i) => i['category'] == category)) {
      category = '';
    }
    if (!h.stock.any((i) => i['location'] == location)) {
      location = '';
    }
    final rows = h.stock.where(
      (i) =>
          i['name'].toString().toLowerCase().contains(query) &&
          (category == '' || i['category'] == category) &&
          (location == '' || i['location'] == location),
    );
    return [
      addButton(context, ref),
      const SizedBox(height: 16),
      TextField(
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          hintText: 'Buscar producto',
        ),
        onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
      ),
      filter(
        'Todas las categorías',
        'category',
        category,
        h,
        (v) => category = v,
      ),
      filter(
        'Todas las ubicaciones',
        'location',
        location,
        h,
        (v) => location = v,
      ),
      heading('Lotes disponibles · ${rows.length}'),
      if (rows.isEmpty)
        panel(
          Icons.kitchen_outlined,
          'Sin productos',
          h.stock.isEmpty
              ? 'Añade tu primer producto para empezar.'
              : 'Prueba otros filtros.',
        ),
      for (final i in rows)
        panel(
          Icons.inventory_2_outlined,
          "${i['name']} · ${amount(i['quantity'])} ${i['unit']}",
          "${i['category']} · ${i['location']}${i['expiry_date'] == null ? '' : '\n${expiryLabel(i['expiry_date'], DateTime.now())}'}${i['purchase_unit_price'] == null ? '' : '\nPrecio unitario: ${cop(i['purchase_unit_price'])}'}",
          tap: () => actions(i),
        ),
    ];
  });
  Future<void> actions(RowData i) async {
    final current = i['quantity'] as num;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(i['name']),
              subtitle: Text(
                "${amount(current)} ${i['unit']} · ${i['location']}",
              ),
            ),
            for (final option in [
              ('Editar lote', Icons.edit_outlined),
              ('Registrar consumo', Icons.restaurant_outlined),
              ('Eliminar lote', Icons.delete_outline),
            ])
              ListTile(
                leading: Icon(option.$2),
                title: Text(option.$1),
                onTap: () => Navigator.pop(c, option.$1),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'Editar lote') {
      final ok = await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(builder: (_) => AddProductScreen(existing: i)),
      );
      if (mounted && ok == true) {
        ref.invalidate(household);
      }
      return;
    }
    final remove = action == 'Eliminar lote';
    num? qty = remove ? current : null;
    final result = await showDialog<num>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final valid =
              qty != null && qty!.isFinite && qty! > 0 && qty! <= current;
          return AlertDialog(
            scrollable: true,
            title: Text(action),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("${i['name']} · ${amount(current)} ${i['unit']}"),
                if (remove)
                  const Text(
                    'Se retirará este lote completo. El historial de gastos se conserva.',
                  )
                else
                  TextField(
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Cantidad consumida',
                      helperText: qty == current
                          ? 'Se retirará el lote completo'
                          : 'Máximo ${amount(current)}',
                      errorText: qty != null && !valid
                          ? 'Cantidad fuera de rango'
                          : null,
                    ),
                    onChanged: (v) => set(
                      () => qty = double.tryParse(v.replaceAll(',', '.')),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(c, qty) : null,
                child: Text(remove ? 'Eliminar' : 'Registrar'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null && mounted) {
      await save(
        context,
        ref,
        (_) =>
            InventoryRepository().consume(i['inventory_id'], current, result),
      );
    }
  }
}
