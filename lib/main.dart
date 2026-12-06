import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'app_shell.dart';
import 'config/supabase_config.dart';
import 'data/schedule_store.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'theme/app_theme.dart';

/// Lets the sync code show a question on screen from anywhere.
final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to Supabase. If this fails (for example, no internet),
  // Tempo still works from the data saved on the device.
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  } catch (e) {
    debugPrint('Could not start Supabase: $e');
  }

  // Load the saved timetable before the first screen is drawn.
  await scheduleStore.load();
  await NotificationService.instance.init();

  // Schedule reminders now, and again after every change to the timetable.
  NotificationService.instance.rescheduleAll(scheduleStore);
  scheduleStore.addListener(
    () => NotificationService.instance.rescheduleAll(scheduleStore),
  );

  // Start automatic syncing with the cloud.
  await SyncService.instance.start(scheduleStore, navigatorKey);

  runApp(const TempoApp());
}

class TempoApp extends StatelessWidget {
  const TempoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tempo',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AppShell(),
    );
  }
}