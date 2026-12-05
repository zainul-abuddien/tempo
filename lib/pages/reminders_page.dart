import 'package:material_ui/material_ui.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// TEMPORARY: only has test buttons for now.
/// The real Reminders page replaces this later.
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          if (onSettingsPressed != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: onSettingsPressed,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notification test', style: textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        'Temporary tools to check that notifications work on this device.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.notifications_active_outlined),
                        label: const Text('Allow notifications'),
                        onPressed: () async {
                          final granted = await NotificationService.instance
                              .requestPermission();
                          if (!context.mounted) return;
                          _message(
                            context,
                            granted
                                ? 'Notifications are allowed.'
                                : 'Notifications are not allowed (or not supported here).',
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Send test notification'),
                        onPressed: () => NotificationService.instance.showTest(),
                      ),
                    ],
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
