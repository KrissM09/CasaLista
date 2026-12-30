import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../database/database_helper.dart';
import '../database/household.dart';
import 'alert_plan.dart';

final alertsProvider = Provider((ref) => InventoryAlerts());

class InventoryAlerts {
  final plugin = FlutterLocalNotificationsPlugin();
  final status = ValueNotifier<String?>(null);
  Future<void> queue = Future.value();
  bool ready = false;
  String? lastPlan;
  AndroidFlutterLocalNotificationsPlugin get android => plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()!;
  Future<void> init() async {
    if (ready) return;
    ready =
        await plugin.initialize(
          settings: const InitializationSettings(
            android: AndroidInitializationSettings('ic_inventory_alert'),
          ),
        ) ??
        false;
    if (!ready) {
      throw StateError('Notificaciones no disponibles');
    }
  }

  Future<bool> request() async {
    await init();
    return await android.requestNotificationsPermission() ?? false;
  }

  NotificationDetails details(String body) => NotificationDetails(
    android: AndroidNotificationDetails(
      'inventory',
      'Inventario',
      channelDescription: 'Existencias y vencimientos del hogar',
      styleInformation: BigTextStyleInformation(body),
    ),
  );
  void refresh(Household home) {
    if (!Platform.isAndroid) return;
    queue = queue.then((_) => sync(home)).catchError((Object error) {
      lastPlan = null;
      debugPrint('Error al actualizar alertas: $error');
      status.value = 'No se pudieron actualizar las alertas. Desactiva y vuelve a activar el interruptor.';
    });
  }

  Future<void> sync(Household home) async {
    final enabled = home.settings['alerts'] == 'on';
    if (!enabled && !ready && home.settings['alerts'] == null) return;
    await init();
    if (!enabled) {
      if (lastPlan != 'off') {
        await plugin.cancelAll();
        await preference(
          await DatabaseHelper.instance.database,
          'alertKeys',
          '[]',
        );
        lastPlan = 'off';
      }
      status.value = null;
      return;
    }
    if (await android.areNotificationsEnabled() != true) {
      lastPlan = null;
      status.value = 'Activa el permiso en Android > Aplicaciones > CasaLista > Notificaciones.';
      return;
    }
    final plan = AlertPlan(home, DateTime.now());
    final signature = jsonEncode([
      plan.current,
      plan.tracked.toList(),
      for (final e in plan.scheduled.entries)
        [e.key.millisecondsSinceEpoch, e.value],
    ]);
    if (signature == lastPlan) return;
    final db = await DatabaseHelper.instance.database;
    final stored = await db.query(
      'settings',
      where: 'key=?',
      whereArgs: ['alertKeys'],
    );
    final seen = (jsonDecode(
      stored.firstOrNull?['value'] as String? ?? '[]',
    ) as List).toSet();
    final pending = await plugin.pendingNotificationRequests();
    for (final id in plan.obsolete(pending.map((p) => p.id))) {
      await plugin.cancel(id: id);
    }
    for (final date in plan.dates) {
      if (!date.isAfter(DateTime.now())) continue;
      final id = plan.idFor(date);
      final body = digest(plan.scheduled[date]!);
      await plugin.zonedSchedule(
        id: id,
        title: 'Vencimientos de tu hogar',
        body: body,
        notificationDetails: details(body),
        scheduledDate: tz.TZDateTime.from(date, tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    final fresh = plan.fresh(seen);
    if (fresh.isNotEmpty) {
      final body = digest(fresh.map((key) => plan.current[key]!));
      await plugin.show(
        id: 1,
        title: 'Revisa tu inventario',
        body: body,
        notificationDetails: details(body),
      );
    } else if (seen.any((key) => !plan.tracked.contains(key))) {
      await plugin.cancel(id: 1);
    }
    await preference(db, 'alertKeys', jsonEncode(plan.tracked.toList()));
    lastPlan = signature;
    status.value = plan.scheduled.length > 450
        ? 'Se programaron las primeras 450 fechas. Abre la app para actualizar las siguientes.'
        : null;
  }
}

class AlertSwitch extends ConsumerStatefulWidget {
  const AlertSwitch({super.key, required this.enabled});
  final bool enabled;
  @override
  ConsumerState<AlertSwitch> createState() => _AlertSwitchState();
}

class _AlertSwitchState extends ConsumerState<AlertSwitch> {
  bool busy = false;
  Future<void> change(bool value) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final service = ref.read(alertsProvider);
      if (value && !await service.request()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Permite las notificaciones en Android > Aplicaciones > CasaLista.',
              ),
            ),
          );
        }
        return;
      }
      await preference(
        await DatabaseHelper.instance.database,
        'alerts',
        value ? 'on' : 'off',
      );
      if (mounted) {
        ref.invalidate(household);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo cambiar la configuración.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    child: ValueListenableBuilder<String?>(
      valueListenable: ref.watch(alertsProvider).status,
      builder: (_, error, child) => SwitchListTile(
        title: const Text('Alertas de inventario'),
        subtitle: Text(
          error ?? 'Existencias bajas y agotadas al actualizar el inventario. Vencimientos cerca de las 9 a. m., siete días antes, el mismo día y al día siguiente.',
        ),
        value: widget.enabled,
        onChanged: busy ? null : change,
      ),
    ),
  );
}
