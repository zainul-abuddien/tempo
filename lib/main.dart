import 'package:material_ui/material_ui.dart';
import 'app_shell.dart';
import 'data/schedule_store.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the saved timetable before the first screen is drawn.
  await scheduleStore.load();
  await NotificationService.instance.init();

  // Schedule reminders now, and again after every change to the timetable.
  NotificationService.instance.rescheduleAll(scheduleStore);
  scheduleStore.addListener(
    () => NotificationService.instance.rescheduleAll(scheduleStore),
  );

  runApp(const TempoApp());
}

class TempoApp extends StatelessWidget {
  const TempoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tempo',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const AppShell(),
    );
  }
}