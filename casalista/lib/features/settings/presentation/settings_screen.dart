import '../../../core/notifications/alerts.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/household.dart';
import '../../../core/widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Section(
    'Ajustes',
    (h) => [
      panel(
        Icons.cottage_outlined,
        'Nombre del hogar',
        h.name,
        tap: () async {
          final name = await askName(
            context,
            'Nombre del hogar',
            initial: h.name,
          );
          if (name != null && context.mounted) {
            await save(context, ref, (db) => preference(db, 'home', name));
          }
        },
      ),
      heading('Notificaciones'),
      AlertSwitch(enabled: h.settings['alerts'] == 'on'),
      heading('Apariencia'),
      for (final mode in ThemeMode.values)
        Card(
          child: ListTile(
            title: Text(['Sistema', 'Claro', 'Oscuro'][mode.index]),
            leading: Icon(
              (h.settings['theme'] ?? 'system') == mode.name
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
            ),
            onTap: () =>
                save(context, ref, (db) => preference(db, 'theme', mode.name)),
          ),
        ),
      heading('Organización'),
      for (final category in [true, false])
        panel(
          category ? Icons.category_outlined : Icons.place_outlined,
          category ? 'Categorías' : 'Ubicaciones',
          'Añadir, renombrar o eliminar',
          tap: () => Navigator.of(
            context,
            rootNavigator: true,
          ).push(MaterialPageRoute(builder: (_) => CatalogScreen(category))),
        ),
      heading('Acerca de'),
      panel(
        Icons.eco_outlined,
        'CasaLista · 1.0.0',
        'Los datos se guardan en este dispositivo. Funciona sin internet.',
      ),
    ],
  );
}

class CatalogScreen extends ConsumerWidget {
  const CatalogScreen(this.category, {super.key});
  final bool category;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(category ? 'Categorías' : 'Ubicaciones')),
    body: Section('Organiza tu hogar', (h) {
      final rows = category ? h.categories : h.locations;
      final table = category ? 'categories' : 'storage_locations';
      Future<void> edit([RowData? row]) async {
        final name = await askName(
          context,
          row == null ? 'Añadir' : 'Renombrar',
          initial: row?['name'] ?? '',
        );
        if (name == null || !context.mounted || name == row?['name']) return;
        if (rows.any(
          (r) => r['name'].toString().toLowerCase() == name.toLowerCase(),
        )) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ese nombre ya existe.')),
          );
          return;
        }
        await save(
          context,
          ref,
          (db) => db.transaction((tx) async {
            if (row == null) {
              await tx.insert(table, {'name': name});
              return;
            }
            await tx.update(
              table,
              {'name': name},
              where: 'id=?',
              whereArgs: [row['id']],
            );
            if (!category) {
              await tx.update(
                'inventory_items',
                {'location': name},
                where: 'location=?',
                whereArgs: [row['name']],
              );
            }
          }),
        );
      }

      Widget tile(RowData row) {
        final reserved = row['name'] == (category ? 'Otros' : 'Despensa');
        final used = category
            ? h.products.any((p) => p['category_id'] == row['id'])
            : h.stock.any((i) => i['location'] == row['name']);
        return Card(
          child: ListTile(
            title: Text(row['name']),
            subtitle: reserved
                ? const Text('Predeterminada')
                : used
                ? const Text('En uso')
                : null,
            trailing: reserved
                ? const Icon(Icons.lock_outline)
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Renombrar',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => edit(row),
                      ),
                      if (!used)
                        IconButton(
                          tooltip: 'Eliminar',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text("¿Eliminar ${row['name']}?"),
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
                            );
                            if (ok == true && context.mounted) {
                              await save(
                                context,
                                ref,
                                (db) => db.delete(
                                  table,
                                  where: 'id=?',
                                  whereArgs: [row['id']],
                                ),
                              );
                            }
                          },
                        ),
                    ],
                  ),
          ),
        );
      }

      return [
        FilledButton.icon(
          onPressed: () => edit(),
          icon: const Icon(Icons.add),
          label: Text(category ? 'Nueva categoría' : 'Nueva ubicación'),
        ),
        const SizedBox(height: 16),
        for (final row in rows) tile(row),
      ];
    }),
  );
}
