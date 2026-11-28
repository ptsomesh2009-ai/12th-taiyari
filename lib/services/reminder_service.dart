import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../data/syllabus_data.dart';
import '../models/tracker_models.dart';

const String _channelId = 'class12_study_reminders';
const String _channelName = 'Study Reminders';
const String _channelDescription =
    'Daily, weekly, and monthly Class 12 board study reminders with snooze';
const String snoozeActionId = 'snooze_action';
const String openAppActionId = 'open_app_action';
const int _snoozeIdOffset = 100000;

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  if (response.actionId == snoozeActionId) {
    unawaited(_handleBackgroundSnooze(response));
  }
}

Future<void> _handleBackgroundSnooze(NotificationResponse response) async {
  try {
    await _ensureTimezoneInitialized();
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    final payload = ReminderPayload.tryParse(response.payload);
    if (payload == null) return;
    await _scheduleSnoozeNotification(plugin, payload);
  } catch (_) {
    // Best-effort in background isolate.
  }
}

Future<void> _ensureTimezoneInitialized() async {
  tz_data.initializeTimeZones();
  try {
    final tzInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
  } catch (_) {
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
  }
}

Future<AndroidScheduleMode> _resolveAndroidScheduleMode(
  FlutterLocalNotificationsPlugin plugin,
) async {
  final android = plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  if (android == null) return AndroidScheduleMode.inexactAllowWhileIdle;
  try {
    final canExact = await android.canScheduleExactNotifications();
    if (canExact == true) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
  } catch (_) {
    // Fallback cleanly to inexact when check isn't supported.
  }
  return AndroidScheduleMode.inexactAllowWhileIdle;
}

Future<void> _scheduleSnoozeNotification(
  FlutterLocalNotificationsPlugin plugin,
  ReminderPayload payload,
) async {
  final safeSeconds = payload.snoozeSeconds
      .clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds);
  final scheduledAt =
      tz.TZDateTime.now(tz.local).add(Duration(seconds: safeSeconds));
  final mode = await _resolveAndroidScheduleMode(plugin);

  await plugin.zonedSchedule(
    id: payload.reminderId + _snoozeIdOffset,
    title: 'Snoozed: ${payload.title}',
    body:
        '${payload.subjectLabel} • Snoozed for ${SnoozeFormatter.readable(safeSeconds)}. Time to study!',
    scheduledDate: scheduledAt,
    notificationDetails: _buildNotificationDetails(safeSeconds),
    androidScheduleMode: mode,
    payload: payload.encode(),
  );
}

NotificationDetails _buildNotificationDetails(int snoozeSeconds) {
  return NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: 'ic_notification',
      category: AndroidNotificationCategory.reminder,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          snoozeActionId,
          'Snooze (${SnoozeFormatter.compact(snoozeSeconds)})',
          showsUserInterface: false,
          cancelNotification: true,
        ),
        const AndroidNotificationAction(
          openAppActionId,
          'Open Tracker',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    ),
  );
}

class ReminderPayload {
  const ReminderPayload({
    required this.reminderId,
    required this.title,
    required this.subjectScope,
    required this.snoozeSeconds,
  });

  final int reminderId;
  final String title;
  final String subjectScope;
  final int snoozeSeconds;

  String get subjectLabel {
    if (subjectScope == 'all') return 'All Subjects';
    return SubjectKey.fromKey(subjectScope).label;
  }

  String encode() => jsonEncode({
        'id': reminderId,
        'title': title,
        'subject': subjectScope,
        'snooze': snoozeSeconds,
      });

  static ReminderPayload? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return ReminderPayload(
        reminderId: (decoded['id'] as num?)?.toInt() ?? 1,
        title: (decoded['title'] as String?) ?? 'Study Reminder',
        subjectScope: (decoded['subject'] as String?) ?? 'all',
        snoozeSeconds: ((decoded['snooze'] as num?)?.toInt() ?? 300)
            .clamp(ReminderItem.minSnoozeSeconds, ReminderItem.maxSnoozeSeconds),
      );
    } catch (_) {
      return null;
    }
  }
}

abstract class ReminderScheduler {
  Future<void> initialize({
    void Function(ReminderPayload payload)? onForegroundSnooze,
  });

  Future<bool> requestPermissions();
  Future<bool> areNotificationsEnabled();
  Future<void> syncReminder(ReminderItem reminder);
  Future<void> cancelReminder(int id);
  Future<void> scheduleSnooze(ReminderItem reminder);
  Future<void> sendInstantTestNotification(ReminderItem reminder);
  void dispose();
}

class LocalNotificationReminderService implements ReminderScheduler {
  LocalNotificationReminderService({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  final Map<int, Timer> _foregroundTimers = {};
  bool _initialized = false;
  void Function(ReminderPayload payload)? _onForegroundSnooze;

  @override
  Future<void> initialize({
    void Function(ReminderPayload payload)? onForegroundSnooze,
  }) async {
    _onForegroundSnooze = onForegroundSnooze;
    if (_initialized) return;

    await _ensureTimezoneInitialized();
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _handleForegroundResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
        ),
      );
    }

    _initialized = true;
  }

  void _handleForegroundResponse(NotificationResponse response) {
    if (response.actionId == snoozeActionId) {
      final payload = ReminderPayload.tryParse(response.payload);
      if (payload != null) {
        unawaited(_triggerSnoozeFromPayload(payload));
        _onForegroundSnooze?.call(payload);
      }
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;

    final notifGranted = await android.requestNotificationsPermission();
    try {
      await android.requestExactAlarmsPermission();
    } catch (_) {
      // Optional on devices where USE_EXACT_ALARM already grants permission.
    }
    return notifGranted ?? true;
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return true;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return false;
    return (await android.areNotificationsEnabled()) ?? true;
  }

  @override
  Future<void> syncReminder(ReminderItem reminder) async {
    final id = reminder.id;
    if (id == null) return;
    if (!reminder.isEnabled) {
      await cancelReminder(id);
      return;
    }
    await initialize();

    final payload = ReminderPayload(
      reminderId: id,
      title: reminder.title,
      subjectScope: reminder.subjectScope,
      snoozeSeconds: reminder.snoozeSeconds,
    );

    final scheduledAt = _nextScheduledDate(reminder);
    final match = switch (reminder.frequency) {
      ReminderFrequency.daily => DateTimeComponents.time,
      ReminderFrequency.weekly => DateTimeComponents.dayOfWeekAndTime,
      ReminderFrequency.monthly => DateTimeComponents.dayOfMonthAndTime,
    };

    final mode = await _resolveAndroidScheduleMode(_plugin);
    await _plugin.zonedSchedule(
      id: id,
      title: reminder.title,
      body:
          '${payload.subjectLabel} • ${reminder.scheduleSummary} (Snooze: ${SnoozeFormatter.readable(reminder.snoozeSeconds)})',
      scheduledDate: scheduledAt,
      notificationDetails: _buildNotificationDetails(reminder.snoozeSeconds),
      androidScheduleMode: mode,
      matchDateTimeComponents: match,
      payload: payload.encode(),
    );
  }

  @override
  Future<void> cancelReminder(int id) async {
    _foregroundTimers.remove(id)?.cancel();
    await _plugin.cancel(id: id);
    await _plugin.cancel(id: id + _snoozeIdOffset);
  }

  @override
  Future<void> scheduleSnooze(ReminderItem reminder) async {
    await initialize();
    final id = reminder.id ?? 999;
    final payload = ReminderPayload(
      reminderId: id,
      title: reminder.title,
      subjectScope: reminder.subjectScope,
      snoozeSeconds: reminder.snoozeSeconds,
    );
    await _triggerSnoozeFromPayload(payload);
  }

  Future<void> _triggerSnoozeFromPayload(ReminderPayload payload) async {
    final snoozeId = payload.reminderId + _snoozeIdOffset;
    _foregroundTimers.remove(payload.reminderId)?.cancel();

    final mode = await _resolveAndroidScheduleMode(_plugin);
    if (mode == AndroidScheduleMode.exactAllowWhileIdle) {
      await _scheduleSnoozeNotification(_plugin, payload);
      return;
    }

    // If only inexact alarms are permitted, schedule OS alarm AND keep a short
    // foreground timer for <= 5 min snoozes so 10-second snoozes stay snappy.
    await _scheduleSnoozeNotification(_plugin, payload);
    if (payload.snoozeSeconds <= 300) {
      _foregroundTimers[payload.reminderId] = Timer(
        Duration(seconds: payload.snoozeSeconds),
        () {
          unawaited(
            _plugin.show(
              id: snoozeId,
              title: 'Snoozed: ${payload.title}',
              body:
                  '${payload.subjectLabel} • Snoozed for ${SnoozeFormatter.readable(payload.snoozeSeconds)}. Time to study!',
              notificationDetails:
                  _buildNotificationDetails(payload.snoozeSeconds),
              payload: payload.encode(),
            ),
          );
        },
      );
    }
  }

  @override
  Future<void> sendInstantTestNotification(ReminderItem reminder) async {
    await initialize();
    final id = reminder.id ?? 999;
    final payload = ReminderPayload(
      reminderId: id,
      title: reminder.title,
      subjectScope: reminder.subjectScope,
      snoozeSeconds: reminder.snoozeSeconds,
    );
    await _plugin.show(
      id: id + 200000,
      title: reminder.title,
      body:
          '${payload.subjectLabel} • Tap Snooze to re-notify in ${SnoozeFormatter.readable(reminder.snoozeSeconds)}.',
      notificationDetails: _buildNotificationDetails(reminder.snoozeSeconds),
      payload: payload.encode(),
    );
  }

  tz.TZDateTime _nextScheduledDate(ReminderItem reminder) {
    final now = tz.TZDateTime.now(tz.local);

    switch (reminder.frequency) {
      case ReminderFrequency.daily:
        var candidate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          reminder.hour,
          reminder.minute,
        );
        if (!candidate.isAfter(now)) {
          candidate = candidate.add(const Duration(days: 1));
        }
        return candidate;

      case ReminderFrequency.weekly:
        var candidate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          reminder.hour,
          reminder.minute,
        );
        var deltaDays = (reminder.weekday - candidate.weekday) % 7;
        if (deltaDays < 0) deltaDays += 7;
        candidate = candidate.add(Duration(days: deltaDays));
        if (!candidate.isAfter(now)) {
          candidate = candidate.add(const Duration(days: 7));
        }
        return candidate;

      case ReminderFrequency.monthly:
        var year = now.year;
        var month = now.month;
        var candidate = _buildMonthlyDate(
          year,
          month,
          reminder.dayOfMonth,
          reminder.hour,
          reminder.minute,
        );
        if (!candidate.isAfter(now)) {
          month += 1;
          if (month > 12) {
            month = 1;
            year += 1;
          }
          candidate = _buildMonthlyDate(
            year,
            month,
            reminder.dayOfMonth,
            reminder.hour,
            reminder.minute,
          );
        }
        return candidate;
    }
  }

  tz.TZDateTime _buildMonthlyDate(
    int year,
    int month,
    int targetDay,
    int hour,
    int minute,
  ) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final clampedDay = targetDay.clamp(1, daysInMonth);
    return tz.TZDateTime(tz.local, year, month, clampedDay, hour, minute);
  }

  @override
  void dispose() {
    for (final timer in _foregroundTimers.values) {
      timer.cancel();
    }
    _foregroundTimers.clear();
  }
}
