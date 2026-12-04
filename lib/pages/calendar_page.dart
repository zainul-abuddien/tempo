import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_editor_dialog.dart';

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

const _weekdayLetters = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

const _fullWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  // The first day of the month being shown.
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  // The date the person tapped (starts on today).
  DateTime _selected = _dateOnly(DateTime.now());

  String _dateText(DateTime date) => '${date.day} ${_months[date.month - 1]}';

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _month = DateTime(now.year, now.month);
      _selected = _dateOnly(now);
    });
  }

  /// Adds a one-time activity for the selected date only.
  Future<void> _addActivity() async {
    final date = _selected;
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => const ActivityEditorDialog(),
    );
    if (result == null) return;
    scheduleStore.addOneTime(date, result);
    if (!mounted) return;
    _showMessage('Added for ${_dateText(date)} only.');
  }

  /// Changes an activity for the selected date only.
  Future<void> _editActivity(Activity activity) async {
    final date = _selected;
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => ActivityEditorDialog(existing: activity),
    );
    if (result == null) return;
    scheduleStore.editForDate(date, result);
    if (!mounted) return;
    _showMessage('Changed for ${_dateText(date)} only.');
  }

  /// Removes an activity from the selected date only.
  Future<void> _deleteActivity(Activity activity) async {
    final date = _selected;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove for this date?'),
        content: Text(
          '"${activity.title}" will be removed on ${_dateText(date)} only. '
          'Other days are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    scheduleStore.removeForDate(date, activity.id);
    if (!mounted) return;
    _showMessage('Removed for ${_dateText(date)} only.');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          TextButton(onPressed: _goToToday, child: const Text('Today')),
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
          final activities = scheduleStore.forDate(_selected);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _changeMonth(-1),
                      ),
                      Expanded(
                        child: Text(
                          '${_months[_month.month - 1]} ${_month.year}',
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => _changeMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final d in _weekdayLetters)
                        Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  _buildGrid(),
                  const SizedBox(height: 24),
                  Text(
                    '${_fullWeekdays[_selected.weekday - 1]}, ${_dateText(_selected)}',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activities.length == 1
                        ? '1 activity'
                        : '${activities.length} activities',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (scheduleStore.hasOverrides(_selected))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        icon: const Icon(Icons.restart_alt),
                        label: const Text('Reset to the weekly schedule'),
                        onPressed: () {
                          scheduleStore.resetDate(_selected);
                          _showMessage(
                            'Weekly schedule restored for ${_dateText(_selected)}.',
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (activities.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'Nothing scheduled for this date.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      ),
                    ),
                  for (final activity in activities) ...[
                    _CalendarTile(
                      activity: activity,
                      onEdit: () => _editActivity(activity),
                      onDelete: () => _deleteActivity(activity),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addActivity,
        icon: const Icon(Icons.add),
        label: const Text('Add activity'),
      ),
    );
  }

  /// The month grid: a row of 7 cells for each week.
  Widget _buildGrid() {
    final firstDay = DateTime(_month.year, _month.month, 1);
    // Weeks start on Monday, so Monday = 0 blank cells before day 1.
    final leading = firstDay.weekday - 1;
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final rowCount = ((leading + daysInMonth) / 7).ceil();
    final today = DateTime.now();

    return Column(
      children: [
        for (var row = 0; row < rowCount; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: _buildCell(
                    row * 7 + col - leading + 1,
                    daysInMonth,
                    today,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildCell(int dayNumber, int daysInMonth, DateTime today) {
    // Cells before day 1 and after the last day are empty.
    if (dayNumber < 1 || dayNumber > daysInMonth) {
      return const SizedBox(height: 56);
    }

    final date = DateTime(_month.year, _month.month, dayNumber);
    final isSelected = _sameDay(date, _selected);
    final isToday = _sameDay(date, today);
    final categories = {
      for (final a in scheduleStore.forDate(date)) a.category,
    }.toList();

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _selected = date),
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.primary : null,
                border: isToday && !isSelected
                    ? Border.all(color: AppColors.primarySoft)
                    : null,
              ),
              child: Text(
                '$dayNumber',
                style: TextStyle(
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 6,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final c in categories)
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.color,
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

class _CalendarTile extends StatelessWidget {
  const _CalendarTile({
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
    final isDone = activity.status == ActivityStatus.completed;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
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
                          color: isDone
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                        ),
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
              if (isDone)
                const Icon(Icons.check_circle, color: AppColors.success),
              IconButton(
                tooltip: 'Remove for this date',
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