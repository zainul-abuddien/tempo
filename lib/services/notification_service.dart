import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../data/schedule_store.dart';
import '../models/activity.dart';

/// Everything about notifications lives here, so the rest of the app
/// only calls simple methods like rescheduleAll().
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'tempo_reminders';
  static const _channelName = 'Activity reminders';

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
    ),
  );

  /// For now notifications are only set up on Android.
  /// (Browsers can't schedule notifications, so the web is handled later.)
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
    );
  }

  // Changes can arrive quickly one after another. Only one rescheduling
  // runs at a time; if more changes arrive meanwhile, it runs once more.
  bool _rescheduling = false;
  bool _rescheduleAgain = false;

  /// Cancels every scheduled reminder and schedules them again from the
  /// current timetable.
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
    await _plugin.cancelAll();

    final mode = await _scheduleMode();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = 0;

    for (var dayOffset = 0; dayOffset < _daysAhead; dayOffset++) {
      final day = DateTime(now.year, now.month, now.day + dayOffset);
      final midnight = tz.TZDateTime(tz.local, day.year, day.month, day.day);

      for (final activity in store.forDate(day)) {
        // Nothing to remind about if it is already done.
        if (activity.status == ActivityStatus.completed) continue;

        for (final minutesBefore in activity.reminders) {
          final fireAt = midnight.add(
            Duration(minutes: activity.startMinutes - minutesBefore),
          );
          if (!fireAt.isAfter(now)) continue;
          if (scheduled >= _maxScheduled) return;

          scheduled++;
          await _plugin.zonedSchedule(
            id: scheduled,
            title: activity.title,
            body: _body(activity, minutesBefore),
            scheduledDate: fireAt,
            notificationDetails: _details,
            androidScheduleMode: mode,
          );
        }
      }
    }
  }

  String _body(Activity activity, int minutesBefore) {
    final time = formatMinutes(activity.startMinutes);
    if (minutesBefore == 0) return 'Starting now ($time)';
    if (minutesBefore == 60) return 'Starts in 1 hour ($time)';
    return 'Starts in $minutesBefore min ($time)';
  }
}