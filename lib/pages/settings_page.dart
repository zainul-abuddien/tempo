import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'sign_in_page.dart';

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
              const _AccountCard(),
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

/// Shows whether someone is signed in, and the sign in / sign out buttons.
class _AccountCard extends StatelessWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context) {
    final client = supabaseClient;

    if (client == null) {
      return const Card(
        child: ListTile(
          leading: Icon(Icons.cloud_off_outlined),
          title: Text('Cloud unavailable'),
          subtitle: Text(
            'Could not connect to the cloud. Tempo still works on this device.',
          ),
        ),
      );
    }

    // Rebuilds by itself whenever someone signs in or out.
    return StreamBuilder(
      stream: client.auth.onAuthStateChange,
      builder: (context, _) {
        final user = client.auth.currentUser;

        if (user == null) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Not signed in'),
              subtitle: const Text(
                'Sign in to keep your timetable in the cloud.',
              ),
              trailing: FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SignInPage(),
                  ),
                ),
                child: const Text('Sign in'),
              ),
            ),
          );
        }

        return Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(user.email ?? 'Signed in'),
                subtitle: const Text(
                  'Signed in. Syncing your timetable comes in the next step.',
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                onTap: () => client.auth.signOut(),
              ),
            ],
          ),
        );
      },
    );
  }
}