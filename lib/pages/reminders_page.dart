import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "Today", "Tomorrow" or the weekday name.
String _dayLabel(DateTime when) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  return _weekdays[day.weekday - 1];
}

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage>
    with WidgetsBindingObserver {
  final _service = NotificationService.instance;

  // Assumed fine until the check finishes, so warnings don't flash.
  bool _allowed = true;
  bool _exact = true;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// When the person comes back from Android's settings screens, check
  /// the permissions again and reschedule (exact timing may have changed).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _service.rescheduleAll(scheduleStore).then((_) => _refresh());
    }
  }

  Future<void> _refresh() async {
    final allowed = await _service.notificationsAllowed();
    final exact = await _service.canScheduleExact();
    final pending = await _service.pendingCount();
    if (!mounted) return;
    setState(() {
      _allowed = allowed;
      _exact = exact;
      _pending = pending;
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
      body: ListenableBuilder(
        listenable: scheduleStore,
        builder: (context, _) {
          final enabled = scheduleStore.remindersEnabled;
          final planned = _service.plan(scheduleStore);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!_service.supported)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Reminders work in the Android app. Browsers cannot show reminders while Tempo is closed, so the web version does not schedule them yet.',
                          style: muted,
                        ),
                      ),
                    ),
                  if (_service.supported) ...[
                    Card(
                      child: SwitchListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 6,
                        ),
                        title: const Text('Reminders'),
                        subtitle: Text(
                          enabled
                              ? 'You will be notified before activities start.'
                              : 'All reminders are off.',
                        ),
                        value: enabled,
                        onChanged: scheduleStore.setRemindersEnabled,
                      ),
                    ),
                    if (!_allowed) ...[
                      const SizedBox(height: 12),
                      _WarningCard(
                        text:
                            'Notifications are blocked, so reminders cannot appear.',
                        buttonLabel: 'Allow notifications',
                        onPressed: () async {
                          await _service.requestPermission();
                          await _refresh();
                        },
                      ),
                    ],
                    if (!_exact) ...[
                      const SizedBox(height: 12),
                      _WarningCard(
                        text:
                            'Exact timing is off, so reminders may arrive a few minutes late.',
                        buttonLabel: 'Turn on exact reminders',
                        onPressed: _service.requestExactAlarms,
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text('Coming up', style: textTheme.titleLarge),
                    const SizedBox(height: 12),
                    if (!enabled)
                      Text('Reminders are off.', style: muted)
                    else if (planned.isEmpty)
                      Text(
                        'No reminders in the next 7 days. Tick a reminder time on an activity to get one.',
                        style: muted,
                      ),
                    for (final item in planned.take(20))
                      _ReminderRow(item: item),
                    if (planned.length > 20)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '+ ${planned.length - 20} more',
                          style: muted,
                        ),
                      ),
                    const SizedBox(height: 24),
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        title: const Text('Test tools'),
                        shape: const Border(),
                        collapsedShape: const Border(),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          20,
                          0,
                          20,
                          20,
                        ),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scheduled by Android right now: $_pending (includes snoozed and test reminders).',
                            style: muted,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                icon: const Icon(Icons.refresh),
                                label: const Text('Refresh'),
                                onPressed: _refresh,
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.sync),
                                label: const Text('Reschedule now'),
                                onPressed: () async {
                                  await _service.rescheduleAll(scheduleStore);
                                  await _refresh();
                                },
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.send_outlined),
                                label: const Text('Send test now'),
                                onPressed: _service.showTest,
                              ),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.timer_outlined),
                                label: const Text('Test in 1 minute'),
                                onPressed: () async {
                                  await _service.scheduleTestInOneMinute();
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
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WarningCard extends StatelessWidget {
  const _WarningCard({
    required this.text,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String text;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: AppColors.warning),
                const SizedBox(width: 12),
                Expanded(child: Text(text)),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.item});

  final PlannedReminder item;

  @override
  Widget build(BuildContext context) {
    final when = item.fireAt;
    final time = formatMinutes(when.hour * 60 + when.minute);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          leading: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.activity.category.color,
            ),
          ),
          title: Text(item.activity.title),
          subtitle: Text(
            '${_dayLabel(when)}, $time  •  ${reminderLabel(item.minutesBefore)}',
          ),
        ),
      ),
    );
  }
}