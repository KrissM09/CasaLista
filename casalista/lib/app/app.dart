import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/database/household.dart';
import 'router.dart';

class CasaListaApp extends ConsumerWidget {
  const CasaListaApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(household).value?.settings['theme'];
    return MaterialApp.router(
      title: 'CasaLista',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode:
          ThemeMode.values.where((m) => m.name == mode).firstOrNull ??
          ThemeMode.system,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
