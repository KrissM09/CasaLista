import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../database/household.dart';
import '../database/database_helper.dart';
import '../../features/inventory/presentation/add_product_screen.dart';

class Section extends ConsumerWidget {
  const Section(this.title, this.content, {super.key});
  final String title;
  final List<Widget> Function(Household) content;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(household);
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
            children: [
              Row(
                children: [
                  Icon(
                    Icons.eco_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'CasaLista',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 20),
              if (state.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(household),
                  child: const Text('Error al leer los datos. Reintentar'),
                )
              else if (state.value case final h?)
                ...content(h)
              else
                const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      ),
    );
  }
}

Widget panel(IconData icon, String title, String detail, {VoidCallback? tap}) =>
    Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(detail),
        onTap: tap,
        trailing: tap == null ? null : const Icon(Icons.chevron_right),
      ),
    );
Widget heading(String title) => Padding(
  padding: const EdgeInsets.only(top: 16, bottom: 12),
  child: Text(
    title,
    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
  ),
);
Widget addButton(BuildContext context, WidgetRef ref) => FilledButton.icon(
  icon: const Icon(Icons.add),
  label: const Text('Añadir producto'),
  onPressed: () async {
    final ok = await Navigator.of(
      context,
      rootNavigator: true,
    ).push<bool>(MaterialPageRoute(builder: (_) => const AddProductScreen()));
    if (ok == true && context.mounted) ref.invalidate(household);
  },
);
Future<bool> save(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function(Database) action,
) async {
  try {
    await action(await DatabaseHelper.instance.database);
    if (context.mounted) ref.invalidate(household);
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se pudo guardar. Revisa los datos e inténtalo de nuevo.',
          ),
        ),
      );
    }
    return false;
  }
}

Future<String?> askName(
  BuildContext context,
  String title, {
  String initial = '',
}) async {
  var value = initial;
  return showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          initialValue: initial,
          autofocus: true,
          maxLength: 50,
          onChanged: (v) => set(() => value = v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: value.isEmpty ? null : () => Navigator.pop(c, value),
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}

Future<void> newList(BuildContext context, WidgetRef ref) async {
  final name = await askName(context, 'Nueva lista');
  if (name != null && context.mounted) {
    await save(
      context,
      ref,
      (db) => db.insert('shopping_lists', {
        'name': name,
        'created_at': DateTime.now().toIso8601String(),
      }),
    );
  }
}
