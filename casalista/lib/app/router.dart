import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/home/presentation/home_screen.dart';
import '../features/inventory/presentation/inventory_screen.dart';
import '../features/shopping/presentation/shopping_screen.dart';
import '../features/savings/presentation/savings_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

const tabs = [
  ('/', 'Inicio', Icons.home_outlined, HomeScreen()),
  ('/inventario', 'Inventario', Icons.inventory_2_outlined, InventoryScreen()),
  ('/compras', 'Compras', Icons.shopping_cart_outlined, ShoppingScreen()),
  ('/ahorro', 'Ahorro', Icons.savings_outlined, SavingsScreen()),
  ('/ajustes', 'Ajustes', Icons.tune, SettingsScreen()),
];
final routerProvider = Provider((ref) {
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (context, state, child) => Scaffold(
          body: child,
          bottomNavigationBar: NavigationBar(
            labelBehavior:
                MediaQuery.sizeOf(context).width < 375 ||
                    MediaQuery.textScalerOf(context).scale(12) > 14
                ? NavigationDestinationLabelBehavior.onlyShowSelected
                : NavigationDestinationLabelBehavior.alwaysShow,
            selectedIndex: tabs.indexWhere((t) => t.$1 == state.uri.path),
            onDestinationSelected: (i) => context.go(tabs[i].$1),
            destinations: [
              for (final t in tabs)
                NavigationDestination(icon: Icon(t.$3), label: t.$2),
            ],
          ),
        ),
        routes: [
          for (final t in tabs)
            GoRoute(
              path: t.$1,
              pageBuilder: (_, state) =>
                  NoTransitionPage(key: state.pageKey, child: t.$4),
            ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
