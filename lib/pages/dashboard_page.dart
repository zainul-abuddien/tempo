import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_editor_dialog.dart';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  /// Done <-> not done. Tapping the circle on a missed activity also
  /// marks it done.
  void _toggle(DateTime date, Activity activity) {
    scheduleStore.setStatus(
      date,
      activity.id,
      activity.status == ActivityStatus.completed
          ? ActivityStatus.pending
          : ActivityStatus.completed,
    );
  }

  void _setStatus(DateTime date, Activity activity, ActivityStatus status) {
    scheduleStore.setStatus(date, activity.id, status);
  }

  /// Changes an activity for today only (for example, a new time).
  Future<void> _editForToday(DateTime date, Activity activity) async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => ActivityEditorDialog(existing: activity),
    );
    if (result == null) return;
    scheduleStore.editForDate(date, result);
    // A rescheduled activity gets a fresh start.
    if (activity.status == ActivityStatus.missed) {
      scheduleStore.setStatus(date, result.id, ActivityStatus.pending);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Changed for today only.')),
    );
  }

  /// Adds an activity for today only (not the repeating weekly schedule).
  Future<void> _quickAdd() async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => const ActivityEditorDialog(),
    );
    if (result == null) return;
    scheduleStore.addOneTime(DateTime.now(), result);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Added for today only.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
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
        builder: (context, _) => _buildBody(context),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _quickAdd,
        icon: const Icon(Icons.add),
        label: const Text('Add activity'),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final dateText =
        '${_weekdays[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]} ${now.year}';

    /// Not done, and the time has already passed.
    bool isOverdue(Activity a) =>
        a.status == ActivityStatus.pending && a.endMinutes <= nowMinutes;

    final activities = scheduleStore.forDate(now);
    final total = activities.length;
    final done = activities
        .where((a) => a.status == ActivityStatus.completed)
        .length;
    // Marked as missed, or overdue without being ticked.
    final missed = activities
        .where((a) => a.status == ActivityStatus.missed || isOverdue(a))
        .length;
    final progress = total == 0 ? 0.0 : done / total;

    // The first unfinished activity that has not ended yet.
    Activity? upNext;
    for (final activity in activities) {
      if (activity.status == ActivityStatus.pending &&
          activity.endMinutes > nowMinutes) {
        upNext = activity;
        break;
      }
    }

    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Text(
              dateText,
              style: textTheme.bodyLarge?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            _ProgressCard(
              progress: progress,
              done: done,
              total: total,
              missed: missed,
            ),
            const SizedBox(height: 12),
            _UpNextCard(activity: upNext),
            const SizedBox(height: 24),
            Text("Today's timetable", style: textTheme.titleLarge),
            const SizedBox(height: 12),
            if (activities.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'Nothing scheduled for today.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ),
            for (final activity in activities) ...[
              _ActivityTile(
                activity: activity,
                isOverdue: isOverdue(activity),
                onToggle: () => _toggle(now, activity),
                onMissed: () =>
                    _setStatus(now, activity, ActivityStatus.missed),
                onClear: () =>
                    _setStatus(now, activity, ActivityStatus.pending),
                onEdit: () => _editForToday(now, activity),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.progress,
    required this.done,
    required this.total,
    required this.missed,
  });

  final double progress;
  final int done;
  final int total;
  final int missed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's progress",
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${(progress * 100).round()}%',
              style: textTheme.displaySmall?.copyWith(
                color: AppColors.primarySoft,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: AppColors.surfaceHigh,
            ),
            const SizedBox(height: 10),
            Text(
              missed > 0
                  ? '$done of $total completed  •  $missed missed'
                  : '$done of $total activities completed',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpNextCard extends StatelessWidget {
  const _UpNextCard({required this.activity});

  final Activity? activity;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a = activity;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: a == null
            ? Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Nothing left for today.',
                      style: textTheme.titleMedium,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Container(
                    width: 6,
                    height: 48,
                    decoration: BoxDecoration(
                      color: a.category.color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Up next',
                          style: textTheme.labelLarge?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(a.title, style: textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(
                          '${formatMinutes(a.startMinutes)} - ${formatMinutes(a.endMinutes)}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({
    required this.activity,
    required this.isOverdue,
    required this.onToggle,
    required this.onMissed,
    required this.onClear,
    required this.onEdit,
  });

  final Activity activity;
  final bool isOverdue;
  final VoidCallback onToggle;
  final VoidCallback onMissed;
  final VoidCallback onClear;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDone = activity.status == ActivityStatus.completed;
    final isMissed = activity.status == ActivityStatus.missed;

    // A small label under the time, only when something needs saying.
    String? label;
    Color? labelColor;
    if (isMissed) {
      label = 'Missed';
      labelColor = AppColors.danger;
    } else if (isOverdue) {
      label = 'Overdue';
      labelColor = AppColors.warning;
    }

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
                    Text(
                      activity.title,
                      style: textTheme.titleMedium?.copyWith(
                        color: isDone || isMissed
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatMinutes(activity.startMinutes)} - ${formatMinutes(activity.endMinutes)}  •  ${activity.category.label}',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (label != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          label,
                          style: textTheme.bodySmall?.copyWith(
                            color: labelColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: isDone ? 'Mark as not done' : 'Mark as done',
              icon: Icon(
                isDone
                    ? Icons.check_circle
                    : isMissed
                        ? Icons.cancel
                        : Icons.radio_button_unchecked,
                color: isDone
                    ? AppColors.success
                    : isMissed
                        ? AppColors.danger
                        : AppColors.textMuted,
              ),
              onPressed: onToggle,
            ),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (choice) {
                if (choice == 'missed') onMissed();
                if (choice == 'edit') onEdit();
                if (choice == 'clear') onClear();
              },
              itemBuilder: (_) => [
                if (!isMissed)
                  const PopupMenuItem(
                    value: 'missed',
                    child: Text('Mark as missed'),
                  ),
                const PopupMenuItem(
                  value: 'edit',
                  child: Text('Edit for today'),
                ),
                if (activity.status != ActivityStatus.pending)
                  const PopupMenuItem(
                    value: 'clear',
                    child: Text('Clear status'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}