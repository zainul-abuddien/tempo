import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../data/schedule_store.dart';
import '../models/activity.dart';

const _channelId = 'tempo_reminders';
const _channelName = 'Activity reminders';

/// The id of the Snooze button on a notification.
const _snoozeActionId = 'snooze';

/// How long the Snooze button delays a reminder, in minutes.
const _snoozeMinutes = 10;

/// Snoozed reminders use ids from here up, so rescheduling the timetable
/// never cancels them.
const _snoozeIdStart = 900000;

/// Handles a tap on a notification button. It is a top-level function so
/// Android can run it even when Tempo is completely closed.
@pragma('vm:entry-point')
void notificationActionBackground(NotificationResponse response) {
  handleNotificationAction(response);
}

Future<void> handleNotificationAction(NotificationResponse response) async {
  if (response.actionId != _snoozeActionId) return;

  // This may run on its own, so everything is set up again here.
  tz_data.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
  final plugin = FlutterLocalNotificationsPlugin();
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin.initialize(
    settings: const InitializationSettings(android: android),
  );

  // The original title and text travel inside the notification's payload.
  var title = 'Tempo';
  var body = '';
  try {
    final data = jsonDecode(response.payload ?? '{}') as Map<String, dynamic>;
    title = data['title'] as String? ?? title;
    body = data['body'] as String? ?? body;
  } catch (_) {}

  final androidImpl = plugin.resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>();
  final exact = await androidImpl?.canScheduleExactNotifications() ?? false;
  final when = tz.TZDateTime.now(tz.local).add(
    const Duration(minutes: _snoozeMinutes),
  );

  await plugin.zonedSchedule(
    id: _snoozeIdStart + DateTime.now().millisecondsSinceEpoch % 90000,
    title: title,
    body: 'Snoozed: $body',
    scheduledDate: when,
    notificationDetails: NotificationService._details,
    androidScheduleMode: exact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle,
    payload: jsonEncode({'title': title, 'body': body}),
  );
}

/// One reminder that is planned to fire.
class PlannedReminder {
  const PlannedReminder({
    required this.fireAt,
    required this.activity,
    required this.minutesBefore,
  });

  final tz.TZDateTime fireAt;
  final Activity activity;
  final int minutesBefore;
}

/// Everything about notifications lives here, so the rest of the app
/// only calls simple methods like rescheduleAll().
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// How many days ahead reminders are scheduled.
  static const _daysAhead = 7;

  /// A safety limit on how many reminders are scheduled at once.
  static const _maxScheduled = 400;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminders for your timetable activities',
      importance: Importance.max,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          _snoozeActionId,
          'Snooze $_snoozeMinutes min',
        ),
      ],
    ),
  );

  /// For now notifications are only set up on Android.
  /// (Browsers can't schedule notifications, so the web is handled later.)
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Can this device show Tempo's reminders at all?
  bool get supported => _supported;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (!_supported || _ready) return;

    // Scheduled times use this time zone (Asia/Kolkata, as planned).
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: android),
      onDidReceiveNotificationResponse: handleNotificationAction,
      onDidReceiveBackgroundNotificationResponse:
          notificationActionBackground,
    );
    _ready = true;
  }

  /// Asks Android for permission to show notifications.
  /// Returns true if allowed.
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    await init();
    final granted = await _android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Is Tempo currently allowed to show notifications?
  Future<bool> notificationsAllowed() async {
    if (!_supported) return false;
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Can Tempo set reminders for exact times? (Android 14+ needs the
  /// "Alarms & reminders" permission to be switched on.)
  Future<bool> canScheduleExact() async {
    if (!_supported) return false;
    await init();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  /// Opens Android's settings screen where the person can allow exact alarms.
  Future<void> requestExactAlarms() async {
    if (!_supported) return;
    await init();
    await _android?.requestExactAlarmsPermission();
  }

  /// How many reminders are waiting to fire.
  Future<int> pendingCount() async {
    if (!_supported) return 0;
    await init();
    return (await _plugin.pendingNotificationRequests()).length;
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    return await canScheduleExact()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  /// Shows one notification right now, to check that everything works.
  Future<void> showTest() async {
    if (!_supported) return;
    await init();
    await _plugin.show(
      id: 0,
      title: 'Tempo test',
      body: 'Notifications are working.',
      notificationDetails: _details,
      payload: jsonEncode({
        'title': 'Tempo test',
        'body': 'Notifications are working.',
      }),
    );
  }

  /// Schedules one notification for one minute from now. Use it, then lock
  /// the phone, to check that reminders arrive in the background.
  Future<void> scheduleTestInOneMinute() async {
    if (!_supported) return;
    await init();
    final when = tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1));
    await _plugin.zonedSchedule(
      id: 999999,
      title: 'Tempo test',
      body: 'This reminder was scheduled one minute ago.',
      scheduledDate: when,
      notificationDetails: _details,
      androidScheduleMode: await _scheduleMode(),
      payload: jsonEncode({
        'title': 'Tempo test',
        'body': 'This reminder was scheduled one minute ago.',
      }),
    );
  }

  /// Every reminder that should fire in the next [days] days, soonest first.
  /// Empty if reminders are switched off. Both the scheduler and the
  /// Reminders page use this, so they always agree.
  List<PlannedReminder> plan(ScheduleStore store, {int days = _daysAhead}) {
    if (!_supported || !store.remindersEnabled) return const [];

    final now = tz.TZDateTime.now(tz.local);
    final result = <PlannedReminder>[];

    for (var dayOffset = 0; dayOffset < days; dayOffset++) {
      final day = DateTime(now.year, now.month, now.day + dayOffset);
      final midnight = tz.TZDateTime(tz.local, day.year, day.month, day.day);

      for (final activity in store.forDate(day)) {
        // Nothing to remind about if it is already done.
        if (activity.status == ActivityStatus.completed) continue;

        for (final minutesBefore in activity.reminders) {
          final fireAt = midnight.add(
            Duration(minutes: activity.startMinutes - minutesBefore),
          );
          if (fireAt.isAfter(now)) {
            result.add(
              PlannedReminder(
                fireAt: fireAt,
                activity: activity,
                minutesBefore: minutesBefore,
              ),
            );
          }
        }
      }
    }

    result.sort((a, b) => a.fireAt.compareTo(b.fireAt));
    return result;
  }

  // Changes can arrive quickly one after another. Only one rescheduling
  // runs at a time; if more changes arrive meanwhile, it runs once more.
  bool _rescheduling = false;
  bool _rescheduleAgain = false;

  /// Cancels the timetable reminders and schedules them again from the
  /// current timetable. Snoozed reminders are left alone.
  Future<void> rescheduleAll(ScheduleStore store) async {
    if (!_supported) return;
    if (_rescheduling) {
      _rescheduleAgain = true;
      return;
    }
    _rescheduling = true;
    try {
      do {
        _rescheduleAgain = false;
        await _scheduleNextDays(store);
      } while (_rescheduleAgain);
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    } finally {
      _rescheduling = false;
    }
  }

  Future<void> _scheduleNextDays(ScheduleStore store) async {
    await init();

    // Cancel only the timetable reminders, not snoozed ones.
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id < _snoozeIdStart) {
        await _plugin.cancel(id: request.id);
      }
    }

    // Empty when the master switch is off.
    final planned = plan(store);
    final mode = await _scheduleMode();
    var id = 0;

    for (final item in planned.take(_maxScheduled)) {
      id++;
      final body = _body(item.activity, item.minutesBefore);
      await _plugin.zonedSchedule(
        id: id,
        title: item.activity.title,
        body: body,
        scheduledDate: item.fireAt,
        notificationDetails: _details,
        androidScheduleMode: mode,
        payload: jsonEncode({'title': item.activity.title, 'body': body}),
      );
    }
  }

  String _body(Activity activity, int minutesBefore) {
    final time = formatMinutes(activity.startMinutes);
    if (minutesBefore == 0) return 'Starting now ($time)';
    if (minutesBefore == 60) return 'Starts in 1 hour ($time)';
    return 'Starts in $minutesBefore min ($time)';
  }
}