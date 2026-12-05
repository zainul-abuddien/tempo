import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Everything about notifications lives here, so the rest of the app
/// only calls simple methods like showTest().
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channelId = 'tempo_reminders';
  static const _channelName = 'Activity reminders';

  /// For now notifications are only set up on Android.
  /// (Browsers can't schedule notifications, so the web is handled later.)
  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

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
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Shows one notification right now, to check that everything works.
  Future<void> showTest() async {
    if (!_supported) return;
    await init();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'Reminders for your timetable activities',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      id: 0,
      title: 'Tempo test',
      body: 'Notifications are working.',
      notificationDetails: details,
    );
  }
}
