import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';

const _shortDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _fullDays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  // Starts on today's weekday (Monday = 1 ... Sunday = 7).
  int _weekday = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Schedule'),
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
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: [
                    for (var day = 1; day <= 7; day++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_shortDays[day - 1]),
                          selected: _weekday == day,
                          onSelected: (_) => setState(() => _weekday = day),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: scheduleStore,
                  builder: (context, _) {
                    final items = scheduleStore.forWeekday(_weekday);

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        Text(_fullDays[_weekday - 1],
                            style: textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          items.length == 1
                              ? '1 activity'
                              : '${items.length} activities',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (items.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                'Nothing scheduled for this day.',
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            ),
                          ),
                        for (final activity in items) ...[
                          _ScheduleTile(activity: activity),
                          const SizedBox(height: 10),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(width: 6, color: activity.category.color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(activity.title, style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${formatMinutes(activity.startMinutes)} - ${formatMinutes(activity.endMinutes)}  •  ${activity.category.label}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}