import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/household.dart';
import '../../../core/widgets/common.dart';

import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) => Section('¡Hola, ${ref.watch(household).value?.name ?? 'Mi hogar'}!', (
    h,
  ) {
    final now = DateTime.now();
    final exp = h.expiring(now);
    return [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [AppColors.forest, AppColors.leaf],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'Gastos del mes',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                Icon(Icons.savings_outlined, color: AppColors.sun, size: 32),
              ],
            ),
            Text(
              cop(h.spent),
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const Divider(color: Colors.white30, height: 30),
            Text(
              '${h.stock.map((i) => i['product_id']).toSet().length} productos en casa   ·   ${h.pending.length} pendientes',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
      heading('Accesos rápidos'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          addButton(context, ref),
          OutlinedButton.icon(
            onPressed: () => newList(context, ref),
            icon: const Icon(Icons.playlist_add),
            label: const Text('Nueva lista'),
          ),
        ],
      ),
      heading('Atención en casa'),
      panel(
        Icons.event_outlined,
        'Vencidos o por vencer en 7 días',
        exp.isEmpty
            ? 'Sin alertas'
            : exp
                  .map(
                    (e) =>
                        "${e['name']} · ${expiryLabel(e['expiry_date'], now)}",
                  )
                  .join('\n'),
        tap: () => context.go('/inventario'),
      ),
      panel(
        Icons.kitchen_outlined,
        'Existencias bajas',
        h.low.isEmpty ? 'Sin alertas' : h.low.map((e) => e['name']).join(', '),
        tap: () => context.go('/inventario'),
      ),
      panel(
        Icons.shopping_bag_outlined,
        'Compras pendientes',
        h.pending.isEmpty
            ? 'Todo al día'
            : h.pending.map((e) => e['name']).join(', '),
        tap: () => context.go('/compras'),
      ),
    ];
  });
}
