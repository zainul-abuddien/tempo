
import 'package:material_ui/material_ui.dart';

import '../data/schedule_store.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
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
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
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
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              _title(context, 'Account'),
              const _AccountCard(),

              // Cloud sync section.
              const _SyncCard(),

              _title(context, 'Reminders'),
              Card(
                child: ListenableBuilder(
                  listenable: scheduleStore,
                  builder: (context, _) => SwitchListTile(
                    secondary: const Icon(
                      Icons.notifications_outlined,
                    ),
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
                        style: TextStyle(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                    Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.dark_mode_outlined),
                      title: Text('Theme'),
                      trailing: Text(
                        'Dark',
                        style: TextStyle(
                          color: AppColors.textMuted,
                        ),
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
                    style: TextStyle(
                      color: AppColors.danger,
                    ),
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

    // Rebuilds whenever someone signs in or out.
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
                leading: const Icon(
                  Icons.account_circle_outlined,
                ),
                title: Text(user.email ?? 'Signed in'),
                subtitle: const Text(
                  'Signed in to your Tempo account.',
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

// --------------------------------------------------
// CLOUD SYNC
// --------------------------------------------------

/// Sync status and manual buttons. Only shown when signed in.
class _SyncCard extends StatefulWidget {
  const _SyncCard();

  @override
  State<_SyncCard> createState() => _SyncCardState();
}

class _SyncCardState extends State<_SyncCard> {
  bool _busy = false;

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  /// Uploads the current device timetable to the cloud.
  Future<void> _upload() async {
    setState(() => _busy = true);

    try {
      await SyncService.instance.uploadNow(scheduleStore);

      _message('Uploaded. The cloud now matches this device.');
    } catch (e) {
      _message('Upload failed: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  /// Downloads the cloud timetable and replaces local data.
  Future<void> _download() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Download from cloud?'),
        content: const Text(
          'This replaces the timetable on this device with the cloud copy. Anything on this device that is not in the cloud will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Replace this device'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() => _busy = true);

    try {
      await SyncService.instance.downloadNow(scheduleStore);

      _message('Downloaded. This device now matches the cloud.');
    } catch (e) {
      _message('Download failed: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = supabaseClient;

    if (client == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder(
      stream: client.auth.onAuthStateChange,
      builder: (context, _) {
        if (client.auth.currentUser == null) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
              child: Text(
                'Cloud sync',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ValueListenableBuilder<String>(
                    valueListenable: SyncService.instance.status,
                    builder: (context, text, _) => ListTile(
                      leading: const Icon(Icons.sync),
                      title: const Text('Tempo syncs automatically'),
                      subtitle: Text(text),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: !_busy,
                    leading: const Icon(
                      Icons.cloud_upload_outlined,
                    ),
                    title: const Text('Upload to cloud now'),
                    subtitle: const Text(
                      "Make the cloud copy match this device's timetable.",
                    ),
                    onTap: _busy ? null : _upload,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: !_busy,
                    leading: const Icon(
                      Icons.cloud_download_outlined,
                    ),
                    title: const Text('Download from cloud now'),
                    subtitle: const Text(
                      'Replace this device with the cloud copy.',
                    ),
                    onTap: _busy ? null : _download,
                  ),
                  if (_busy)
                    const LinearProgressIndicator(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
