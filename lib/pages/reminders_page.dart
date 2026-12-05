import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

/// TEMPORARY: a status and test panel. The real Reminders page comes later.
class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  int _pending = 0;
  bool _exactAllowed = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final pending = await NotificationService.instance.pendingCount();
    final exact = await NotificationService.instance.canScheduleExact();
    if (!mounted) return;
    setState(() {
      _pending = pending;
      _exactAllowed = exact;
    });
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(color: AppColors.textMuted);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reminders'),
        actions: [
          if (widget.onSettingsPressed != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: widget.onSettingsPressed,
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
                      Text('Status', style: textTheme.titleLarge),
                      const SizedBox(height: 12),
                      Text(
                        'Scheduled reminders: $_pending',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _exactAllowed
                            ? 'Exact-time reminders: allowed'
                            : 'Exact-time reminders: NOT allowed (reminders may arrive late)',
                        style: muted,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.notifications_active_outlined),
                            label: const Text('Allow notifications'),
                            onPressed: () async {
                              final granted = await NotificationService.instance
                                  .requestPermission();
                              if (!mounted) return;
                              _message(
                                granted
                                    ? 'Notifications are allowed.'
                                    : 'Notifications are not allowed (or not supported here).',
                              );
                            },
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.alarm),
                            label: const Text('Allow exact reminders'),
                            onPressed: () =>
                                NotificationService.instance.requestExactAlarms(),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.refresh),
                            label: const Text('Refresh'),
                            onPressed: _refresh,
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.sync),
                            label: const Text('Reschedule now'),
                            onPressed: () async {
                              await NotificationService.instance
                                  .rescheduleAll(scheduleStore);
                              await _refresh();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tests', style: textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        'Editing anything in Tempo reschedules all reminders and cancels the 1-minute test.',
                        style: muted,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(Icons.send_outlined),
                            label: const Text('Send test now'),
                            onPressed: () =>
                                NotificationService.instance.showTest(),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.timer_outlined),
                            label: const Text('Test in 1 minute'),
                            onPressed: () async {
                              await NotificationService.instance
                                  .scheduleTestInOneMinute();
                              await _refresh();
                              if (!mounted) return;
                              _message(
                                'Scheduled. Lock your phone and wait about a minute.',
                              );
                            },
                          ),
                        ],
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