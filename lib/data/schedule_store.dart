
import 'package:flutter/foundation.dart';
import '../models/activity.dart';

/// Holds the weekly timetable: one list of activities per weekday.
/// Weekdays use Dart's numbers: Monday = 1 ... Sunday = 7.
class ScheduleStore extends ChangeNotifier {
  // TEMPORARY sample data. Later this is loaded from saved storage.
  final Map<int, List<Activity>> _weekly = {
    DateTime.monday: [
      const Activity(
        id: 'mon-1',
        title: 'Study block',
        category: ActivityCategory.general,
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      ),
      const Activity(
        id: 'mon-2',
        title: 'Gym: upper body',
        category: ActivityCategory.fitness,
        startMinutes: 17 * 60 + 30,
        endMinutes: 18 * 60 + 30,
      ),
    ],
    DateTime.tuesday: [
      const Activity(
        id: 'tue-1',
        title: 'Morning run',
        category: ActivityCategory.fitness,
        startMinutes: 6 * 60,
        endMinutes: 6 * 60 + 45,
      ),
      const Activity(
        id: 'tue-2',
        title: 'Study block',
        category: ActivityCategory.general,
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      ),
      const Activity(
        id: 'tue-3',
        title: 'Review notes',
        category: ActivityCategory.general,
        startMinutes: 20 * 60,
        endMinutes: 21 * 60,
      ),
    ],
    DateTime.wednesday: [
      const Activity(
        id: 'wed-1',
        title: 'Study block',
        category: ActivityCategory.general,
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      ),
      const Activity(
        id: 'wed-2',
        title: 'Gym: lower body',
        category: ActivityCategory.fitness,
        startMinutes: 17 * 60 + 30,
        endMinutes: 18 * 60 + 30,
      ),
    ],
    DateTime.thursday: [
      const Activity(
        id: 'thu-1',
        title: 'Study block',
        category: ActivityCategory.general,
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      ),
      const Activity(
        id: 'thu-2',
        title: 'Review notes',
        category: ActivityCategory.general,
        startMinutes: 20 * 60,
        endMinutes: 21 * 60,
      ),
    ],
    DateTime.friday: [
      const Activity(
        id: 'fri-1',
        title: 'Study block',
        category: ActivityCategory.general,
        startMinutes: 10 * 60,
        endMinutes: 12 * 60,
      ),
      const Activity(
        id: 'fri-2',
        title: 'Gym: full body',
        category: ActivityCategory.fitness,
        startMinutes: 17 * 60 + 30,
        endMinutes: 18 * 60 + 30,
      ),
    ],
    DateTime.saturday: [
      const Activity(
        id: 'sat-1',
        title: 'Morning run',
        category: ActivityCategory.fitness,
        startMinutes: 6 * 60,
        endMinutes: 6 * 60 + 45,
      ),
      const Activity(
        id: 'sat-2',
        title: 'Plan the week',
        category: ActivityCategory.general,
        startMinutes: 9 * 60,
        endMinutes: 9 * 60 + 30,
      ),
    ],
    DateTime.sunday: [],
  };

  // One-time activities, keyed by date text like "2026-12-03".
  final Map<String, List<Activity>> _oneTime = {};

  // Completion status for one activity on one date.
  // Key format: "2026-12-03|activity-id".
  final Map<String, ActivityStatus> _statuses = {};

  // Weekly activities hidden on one date.
  final Set<String> _hidden = {};

  // Weekly activities edited for one date only.
  final Map<String, Activity> _edited = {};

  /// Converts a date into YYYY-MM-DD format.
  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The activities for one weekday, sorted by start time.
  List<Activity> forWeekday(int weekday) {
    final list = [...?_weekly[weekday]];
    list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return list;
  }

  /// Adds an activity to a weekday.
  void add(int weekday, Activity activity) {
    _weekly.putIfAbsent(weekday, () => []).add(activity);
    notifyListeners();
  }

  /// Replaces the activity that has the same id.
  void update(int weekday, Activity activity) {
    final list = _weekly[weekday];
    if (list == null) return;

    final i = list.indexWhere((a) => a.id == activity.id);
    if (i == -1) return;

    list[i] = activity;
    notifyListeners();
  }

  /// Removes the activity with this id from a weekday.
  void remove(int weekday, String id) {
    _weekly[weekday]?.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  /// Everything happening on one date:
  /// weekly schedule minus hidden activities,
  /// edited weekly activities, and one-time activities.
  /// Results are sorted by start time and include completion status.
  List<Activity> forDate(DateTime date) {
    final key = _dateKey(date);

    final weekly = [
      for (final a in forWeekday(date.weekday))
        if (!_hidden.contains('$key|${a.id}'))
          _edited['$key|${a.id}'] ?? a,
    ];

    final list = [...weekly, ...?_oneTime[key]];

    list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));

    return [
      for (final a in list)
        a.copyWith(
          status: _statuses['$key|${a.id}'] ?? ActivityStatus.pending,
        ),
    ];
  }

  /// Adds an activity for one date only.
  /// The weekly schedule is not changed.
  void addOneTime(DateTime date, Activity activity) {
    _oneTime.putIfAbsent(_dateKey(date), () => []).add(activity);
    notifyListeners();
  }

  /// Marks an activity done or pending on one date only.
  void setStatus(DateTime date, String activityId, ActivityStatus status) {
    _statuses['${_dateKey(date)}|$activityId'] = status;
    notifyListeners();
  }

  /// Copies one weekday's activities onto other weekdays.
  /// If replace is true, each target day is cleared first.
  void copyDay({
    required int from,
    required List<int> to,
    required bool replace,
  }) {
    final source = [...?_weekly[from]];

    for (final day in to) {
      if (day == from) continue;

      final target = _weekly.putIfAbsent(day, () => []);

      if (replace) {
        target.clear();
      }

      for (final a in source) {
        target.add(
          Activity(
            id: '${a.id}-to-$day-${DateTime.now().microsecondsSinceEpoch}',
            title: a.title,
            category: a.category,
            startMinutes: a.startMinutes,
            endMinutes: a.endMinutes,
          ),
        );
      }
    }

    notifyListeners();
  }

  /// Changes an activity for one date only.
  /// One-time activities are changed directly.
  /// Weekly activities get an edited copy for that date.
  void editForDate(DateTime date, Activity updated) {
    final key = _dateKey(date);
    final list = _oneTime[key];

    final i = list?.indexWhere((a) => a.id == updated.id) ?? -1;

    if (list != null && i != -1) {
      list[i] = updated;
    } else {
      _edited['$key|${updated.id}'] = updated;
    }

    notifyListeners();
  }

  /// Removes an activity for one date only.
  void removeForDate(DateTime date, String id) {
    final key = _dateKey(date);
    final list = _oneTime[key];

    if (list != null && list.any((a) => a.id == id)) {
      list.removeWhere((a) => a.id == id);
    } else {
      _hidden.add('$key|$id');
    }

    notifyListeners();
  }

  /// True if this date has weekly activities that were changed or removed.
  bool hasOverrides(DateTime date) {
    final prefix = '${_dateKey(date)}|';

    return _hidden.any((k) => k.startsWith(prefix)) ||
        _edited.keys.any((k) => k.startsWith(prefix));
  }

  /// Brings back the weekly schedule for one date.
  /// One-time activities stay.
  void resetDate(DateTime date) {
    final prefix = '${_dateKey(date)}|';

    _hidden.removeWhere((k) => k.startsWith(prefix));
    _edited.removeWhere((k, _) => k.startsWith(prefix));

    notifyListeners();
  }
}

/// The one shared copy of the schedule used by all pages.
final scheduleStore = ScheduleStore();
