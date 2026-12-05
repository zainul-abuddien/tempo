import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../theme/app_theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
          'This removes every activity in your weekly schedule, all one-time activities, done and missed marks, and date-specific changes. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    scheduleStore.clearAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All data cleared.')),
    );
  }

  Widget _title(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textMuted,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              _title(context, 'Account'),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.person_outline),
                  title: Text('Not signed in'),
                  subtitle: Text(
                    'Sign-in and cloud sync are coming. For now your data is saved on this device only.',
                  ),
                ),
              ),
              _title(context, 'Reminders'),
              Card(
                child: ListenableBuilder(
                  listenable: scheduleStore,
                  builder: (context, _) => SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('Reminders'),
                    subtitle: const Text(
                      'Notify me before activities start.',
                    ),
                    value: scheduleStore.remindersEnabled,
                    onChanged: scheduleStore.setRemindersEnabled,
                  ),
                ),
              ),
              _title(context, 'Preferences'),
              const Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.public),
                      title: Text('Time zone'),
                      trailing: Text(
                        'Asia/Kolkata',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                    Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.dark_mode_outlined),
                      title: Text('Theme'),
                      trailing: Text(
                        'Dark',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
              _title(context, 'Data'),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.danger,
                  ),
                  title: const Text(
                    'Clear all my data',
                    style: TextStyle(color: AppColors.danger),
                  ),
                  subtitle: const Text(
                    'Removes every activity, mark and edit. Use it to start your own timetable from scratch.',
                  ),
                  onTap: () => _confirmClear(context),
                ),
              ),
              _title(context, 'About'),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('Tempo'),
                  subtitle: Text(
                    'Personal timetable and smart reminders. Still in development.',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}