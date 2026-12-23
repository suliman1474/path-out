import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../ui/app_theme.dart';
import '../widgets/game_chrome.dart';
import 'progress_store.dart';
import 'reminder_plan.dart';

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  static const _reminderId = 1001;
  static const _channelId = 'path_out_reminders';

  final _plugin = FlutterLocalNotificationsPlugin();
  final _store = ProgressStore();
  bool _ready = false;
  bool _foreground = true;

  Future<void> init() async {
    if (_ready) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      const android = AndroidInitializationSettings('ic_stat_notify');
      await _plugin.initialize(
        settings: const InitializationSettings(android: android),
      );
      _ready = true;
    } catch (error) {
      debugPrint('Notifications init failed: $error');
    }
  }

  Future<void> onForeground() async {
    _foreground = true;
    await _cancelReminder();
  }

  Future<void> onBackground() async {
    _foreground = false;
    await scheduleReminder();
  }

  Future<void> scheduleReminder({DateTime? now}) async {
    if (!_ready || _foreground) return;
    if (!await _store.notifyEnabled()) return;
    if (!await _notificationsAllowed()) return;

    final clock = now ?? DateTime.now();
    final lives = await _store.lives(now: clock);
    final daily = await _store.daily(now: clock);
    final plan = ReminderPlanner.plan(
      lives: lives,
      dailyCleared: daily.cleared,
      now: clock,
    );
    await _cancelReminder();
    if (plan == null || _foreground) return;

    final when = tz.TZDateTime.from(plan.when, tz.local);
    if (!when.isAfter(tz.TZDateTime.now(tz.local))) return;

    try {
      await _plugin.zonedSchedule(
        id: _reminderId,
        title: plan.title,
        body: plan.body,
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Reminders',
            channelDescription: 'Lives refill and daily board reminders',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      if (_foreground) await _cancelReminder();
    } catch (error) {
      debugPrint('Reminder schedule failed: $error');
    }
  }

  Future<void> maybeAskAfterFirstWin(BuildContext context) async {
    if (await _store.askedNotify()) return;
    if (!context.mounted) return;

    final allow = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Reminders',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      pageBuilder: (dialogContext, _, _) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Material(
              color: Colors.transparent,
              child: GamePanel(
                ribbon: 'Reminders',
                ribbonColor: AppColors.teal,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Want a ping when your lives are full, or when today\'s board is waiting?',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700, height: 1.35),
                    ),
                    const SizedBox(height: 16),
                    GameButton(
                      label: 'Allow reminders',
                      onTap: () => Navigator.of(dialogContext).pop(true),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(false),
                      child: const Text(
                        'Not now',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    await _store.markAskedNotify();
    if (allow != true) {
      await _store.setNotifyEnabled(false);
      return;
    }

    await init();
    final granted = await _requestPermission();
    await _store.setNotifyEnabled(granted);
  }

  Future<bool> _requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission();
    if (granted != null) return granted;
    return await android.areNotificationsEnabled() ?? false;
  }

  Future<bool> _notificationsAllowed() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    return await android.areNotificationsEnabled() ?? false;
  }

  Future<void> _cancelReminder() async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: _reminderId);
    } catch (error) {
      debugPrint('Reminder cancel failed: $error');
    }
  }
}
