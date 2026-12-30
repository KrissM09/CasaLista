import '../core/notifications/alerts.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/database/household.dart';
import 'router.dart';

class CasaListaApp extends ConsumerStatefulWidget {
  const CasaListaApp({super.key});
  @override
  ConsumerState<CasaListaApp> createState() => _AppState();
}

class _AppState extends ConsumerState<CasaListaApp> {
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    ref.listenManual(household, (_, next) {
      if (next is AsyncData<Household>) {
        ref.read(alertsProvider).refresh(next.value);
      }
    }, fireImmediately: true);
    lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(household));
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
