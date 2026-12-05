import 'package:material_ui/material_ui.dart';
import '../data/schedule_store.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';

const _dayLetters = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// What happened on one day.
class _DayStats {
  _DayStats(this.date);

  final DateTime date;
  int completed = 0;
  int missed = 0;

  /// Completed or missed. Activities still ahead are not counted.
  int get due => completed + missed;

  /// Share completed, or null if nothing was due that day.
  double? get rate => due == 0 ? null : completed / due;
}

class _CategoryStats {
  int completed = 0;
  int missed = 0;

  int get due => completed + missed;
  double? get rate => due == 0 ? null : completed / due;
}

class _WeekStats {
  _WeekStats(this.days, this.categories);

  final List<_DayStats> days;
  final Map<ActivityCategory, _CategoryStats> categories;

  int get completed => days.fold(0, (sum, d) => sum + d.completed);
  int get missed => days.fold(0, (sum, d) => sum + d.missed);
  int get due => completed + missed;
  double? get rate => due == 0 ? null : completed / due;
}

/// Looks at the last 7 days (today included) and counts what was done.
_WeekStats _computeWeek(DateTime now) {
  final nowMinutes = now.hour * 60 + now.minute;
  final categories = {
    for (final c in ActivityCategory.values) c: _CategoryStats(),
  };
  final days = <_DayStats>[];

  for (var back = 6; back >= 0; back--) {
    final date = DateTime(now.year, now.month, now.day - back);
    final stats = _DayStats(date);
    final isToday = back == 0;

    for (final a in scheduleStore.forDate(date)) {
      // On earlier days every activity's time has passed.
      final timePassed = !isToday || a.endMinutes <= nowMinutes;

      if (a.status == ActivityStatus.completed) {
        stats.completed++;
        categories[a.category]!.completed++;
      } else if (a.status == ActivityStatus.missed ||
          (a.status == ActivityStatus.pending && timePassed)) {
        stats.missed++;
        categories[a.category]!.missed++;
      }
      // Anything else is still ahead today, so it is not counted yet.
    }
    days.add(stats);
  }

  return _WeekStats(days, categories);
}

String _percent(double? rate) =>
    rate == null ? '-' : '${(rate * 100).round()}%';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key, this.onSettingsPressed});

  /// Only given on phones, where Settings is opened from the top bar.
  final VoidCallback? onSettingsPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          if (onSettingsPressed != null)
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: onSettingsPressed,
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: scheduleStore,
        builder: (context, _) {
          final now = DateTime.now();
          final week = _computeWeek(now);
          final textTheme = Theme.of(context).textTheme;
          final muted = textTheme.bodyMedium?.copyWith(
            color: AppColors.textMuted,
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _SummaryCard(week: week),
                  const SizedBox(height: 12),
                  _BarsCard(days: week.days, today: now),
                  const SizedBox(height: 12),
                  _CategoryCard(week: week),
                  const SizedBox(height: 16),
                  Text(
                    'Completed = ticked off. Missed = marked missed, or its time passed without being ticked. Activities still ahead today are not counted yet. Past days follow your current weekly schedule.',
                    style: muted,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.week});

  final _WeekStats week;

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
              'This week',
              style: textTheme.titleMedium?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _percent(week.rate),
              style: textTheme.displaySmall?.copyWith(
                color: AppColors.primarySoft,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${week.completed} completed  •  ${week.missed} missed',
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

class _BarsCard extends StatelessWidget {
  const _BarsCard({required this.days, required this.today});

  final List<_DayStats> days;
  final DateTime today;

  static const double _maxBarHeight = 100;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Last 7 days', style: textTheme.titleMedium),
            const SizedBox(height: 16),
            SizedBox(
              height: 160,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in days) _buildBar(context, day),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBar(BuildContext context, _DayStats day) {
    final textTheme = Theme.of(context).textTheme;
    final isToday = day.date.year == today.year &&
        day.date.month == today.month &&
        day.date.day == today.day;
    final rate = day.rate;
    // Days with nothing due get a thin stub so the row still lines up.
    final barHeight = rate == null ? 4.0 : 4 + (_maxBarHeight - 4) * rate;

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            _percent(rate),
            style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 4),
          Container(
            height: barHeight,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: rate == null
                  ? AppColors.surfaceHigh
                  : (isToday ? AppColors.primarySoft : AppColors.primary),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _dayLetters[day.date.weekday - 1],
            style: textTheme.labelMedium?.copyWith(
              color: isToday ? AppColors.primarySoft : AppColors.textMuted,
              fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.week});

  final _WeekStats week;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('By category', style: textTheme.titleMedium),
            const SizedBox(height: 16),
            for (final category in ActivityCategory.values)
              _categoryRow(context, category, week.categories[category]!),
          ],
        ),
      ),
    );
  }

  Widget _categoryRow(
    BuildContext context,
    ActivityCategory category,
    _CategoryStats stats,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: category.color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(category.label)),
              Text(
                stats.due == 0
                    ? 'nothing due'
                    : '${stats.completed}/${stats.due}  •  ${_percent(stats.rate)}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: stats.rate ?? 0,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            color: category.color,
            backgroundColor: AppColors.surfaceHigh,
          ),
        ],
      ),
    );
  }
}