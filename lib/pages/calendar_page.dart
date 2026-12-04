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

enum _CalendarView { month, week, day }

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The Monday of the week that contains [d].
DateTime _weekStart(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1));

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  _CalendarView _view = _CalendarView.month;
  // The first day of the month being shown in the month view.
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  // The date the person tapped (starts on today).
  DateTime _selected = _dateOnly(DateTime.now());

  String _dateText(DateTime date) => '${date.day} ${_months[date.month - 1]}';

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  /// Selects a date and keeps the month grid on that date's month.
  void _select(DateTime date) {
    setState(() {
      _selected = _dateOnly(date);
      _month = DateTime(date.year, date.month);
    });
  }

  void _openDay(DateTime date) {
    _select(date);
    setState(() => _view = _CalendarView.day);
  }

  /// Moves back (-1) or forward (+1) by a month, week or day.
  void _move(int delta) {
    if (_view == _CalendarView.month) {
      setState(() {
        _month = DateTime(_month.year, _month.month + delta);
      });
    } else if (_view == _CalendarView.week) {
      _select(
        DateTime(_selected.year, _selected.month, _selected.day + 7 * delta),
      );
    } else {
      _select(DateTime(_selected.year, _selected.month, _selected.day + delta));
    }
  }

  String _headerTitle() {
    if (_view == _CalendarView.month) {
      return '${_months[_month.month - 1]} ${_month.year}';
    }
    if (_view == _CalendarView.week) {
      final start = _weekStart(_selected);
      final end = DateTime(start.year, start.month, start.day + 6);
      return '${_dateText(start)} - ${_dateText(end)} ${end.year}';
    }
    return '${_fullWeekdays[_selected.weekday - 1]}, ${_dateText(_selected)} ${_selected.year}';
  }

  /// Adds a one-time activity for one date only.
  Future<void> _addActivity(DateTime date) async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => const ActivityEditorDialog(),
    );
    if (result == null) return;
    scheduleStore.addOneTime(date, result);
    if (!mounted) return;
    _showMessage('Added for ${_dateText(date)} only.');
  }

  /// Changes an activity for one date only.
  Future<void> _editActivity(DateTime date, Activity activity) async {
    final result = await showDialog<Activity>(
      context: context,
      builder: (_) => ActivityEditorDialog(existing: activity),
    );
    if (result == null) return;
    scheduleStore.editForDate(date, result);
    if (!mounted) return;
    _showMessage('Changed for ${_dateText(date)} only.');
  }

  /// Removes an activity from one date only.
  Future<void> _deleteActivity(DateTime date, Activity activity) async {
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
          TextButton(
            onPressed: () => _select(DateTime.now()),
            child: const Text('Today'),
          ),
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
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Center(
                    child: SegmentedButton<_CalendarView>(
                      segments: const [
                        ButtonSegment(
                          value: _CalendarView.month,
                          label: Text('Month'),
                        ),
                        ButtonSegment(
                          value: _CalendarView.week,
                          label: Text('Week'),
                        ),
                        ButtonSegment(
                          value: _CalendarView.day,
                          label: Text('Day'),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (choice) =>
                          setState(() => _view = choice.first),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous',
                        icon: const Icon(Icons.chevron_left),
                        onPressed: () => _move(-1),
                      ),
                      Expanded(
                        child: Text(
                          _headerTitle(),
                          textAlign: TextAlign.center,
                          style: _view == _CalendarView.month
                              ? textTheme.titleLarge
                              : textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next',
                        icon: const Icon(Icons.chevron_right),
                        onPressed: () => _move(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._viewChildren(textTheme),
                ],
              ),
            ),
          );
        },
      ),
      // In the week view every day has its own + button instead.
      floatingActionButton: _view == _CalendarView.week
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addActivity(_selected),
              icon: const Icon(Icons.add),
              label: const Text('Add activity'),
            ),
    );
  }

  /// The part of the page that changes with the Month / Week / Day choice.
  List<Widget> _viewChildren(TextTheme textTheme) {
    if (_view == _CalendarView.month) {
      return [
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
        ..._dayChildren(_selected, textTheme),
      ];
    }

    if (_view == _CalendarView.week) {
      final start = _weekStart(_selected);
      return [
        for (var i = 0; i < 7; i++)
          ..._dayChildren(
            DateTime(start.year, start.month, start.day + i),
            textTheme,
            compact: true,
          ),
      ];
    }

    return _dayChildren(_selected, textTheme);
  }

  /// A heading and the activity cards for one date.
  /// [compact] is the smaller version used for each day of the week view.
  List<Widget> _dayChildren(
    DateTime date,
    TextTheme textTheme, {
    bool compact = false,
  }) {
    final activities = scheduleStore.forDate(date);
    final isToday = _sameDay(date, DateTime.now());
    final heading = compact
        ? '${_weekdayLetters[date.weekday - 1]}, ${_dateText(date)}'
        : '${_fullWeekdays[date.weekday - 1]}, ${_dateText(date)}';
    final headingStyle = compact ? textTheme.titleMedium : textTheme.titleLarge;

    return [
      Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: compact ? () => _openDay(date) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  heading,
                  style: headingStyle?.copyWith(
                    color: compact && isToday ? AppColors.primarySoft : null,
                  ),
                ),
              ),
            ),
          ),
          if (compact)
            IconButton(
              tooltip: 'Add activity on this date',
              icon: const Icon(Icons.add),
              onPressed: () => _addActivity(date),
            ),
        ],
      ),
      if (!compact)
        Text(
          activities.length == 1
              ? '1 activity'
              : '${activities.length} activities',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
      if (scheduleStore.hasOverrides(date))
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reset to the weekly schedule'),
            onPressed: () {
              scheduleStore.resetDate(date);
              _showMessage('Weekly schedule restored for ${_dateText(date)}.');
            },
          ),
        ),
      SizedBox(height: compact ? 4 : 16),
      if (activities.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: compact ? 8 : 32),
          child: Center(
            child: Text(
              'Nothing scheduled for this date.',
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ),
        ),
      for (final activity in activities) ...[
        _CalendarTile(
          activity: activity,
          onEdit: () => _editActivity(date, activity),
          onDelete: () => _deleteActivity(date, activity),
        ),
        const SizedBox(height: 10),
      ],
      if (compact) const SizedBox(height: 12),
    ];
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
      onTap: () => _select(date),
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