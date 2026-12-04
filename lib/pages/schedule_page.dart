
import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_editor_dialog.dart';
import '../widgets/copy_day_dialog.dart';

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

  /// Adds a new activity.
  Future<void> _addActivity() async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => const ActivityEditorDialog(),
    );

    if (!mounted || result == null) return;

    scheduleStore.add(_weekday, result);
  }

  /// Edits an existing activity.
  Future<void> _editActivity(Activity activity) async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => ActivityEditorDialog(existing: activity),
    );

    if (!mounted || result == null) return;

    scheduleStore.update(_weekday, result);
  }

  /// Deletes an activity after confirmation.
  Future<void> _deleteActivity(Activity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text(
          '"${activity.title}" will be removed from ${_fullDays[_weekday - 1]}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    scheduleStore.remove(_weekday, activity.id);
  }

  /// Copies one weekday's activities to other weekdays.
  Future<void> _copyDay() async {
    if (scheduleStore.forWeekday(_weekday).isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This day has nothing to copy.'),
        ),
      );
      return;
    }

    final choice = await showDialog<CopyDayChoice>(
      context: context,
      builder: (_) => CopyDayDialog(fromWeekday: _weekday),
    );

    if (!mounted || choice == null) return;

    scheduleStore.copyDay(
      from: _weekday,
      to: choice.days,
      replace: choice.replace,
    );

    final names = choice.days
        .map((d) => _shortDays[d - 1])
        .join(', ');

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied to $names.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Schedule'),
        actions: [
          IconButton(
            tooltip: 'Copy this day to other days',
            icon: const Icon(Icons.copy_all),
            onPressed: _copyDay,
          ),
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
                          onSelected: (_) {
                            setState(() => _weekday = day);
                          },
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
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      children: [
                        Text(
                          _fullDays[_weekday - 1],
                          style: textTheme.titleLarge,
                        ),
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
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),

                        for (final activity in items) ...[
                          _ScheduleTile(
                            activity: activity,
                            onEdit: () => _editActivity(activity),
                            onDelete: () => _deleteActivity(activity),
                          ),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addActivity,
        icon: const Icon(Icons.add),
        label: const Text('Add activity'),
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({
    required this.activity,
    required this.onEdit,
    required this.onDelete,
  });

  final Activity activity;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(
                width: 6,
                color: activity.category.color,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: textTheme.titleMedium,
                      ),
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
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline),
                color: AppColors.textMuted,
                onPressed: onDelete,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
