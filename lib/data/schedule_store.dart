
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity.dart';

/// Holds the weekly timetable: one list of activities per weekday.
/// Weekdays use Dart's numbers: Monday = 1 ... Sunday = 7.
class ScheduleStore extends ChangeNotifier {
  // TEMPORARY sample data for the first run.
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

  // One-time activities, keyed by date: YYYY-MM-DD.
  final Map<String, List<Activity>> _oneTime = {};

  // Completion status for an activity on a particular date.
  final Map<String, ActivityStatus> _statuses = {};

  // Weekly activities hidden on a particular date.
  final Set<String> _hidden = {};

  // Weekly activities edited on a particular date.
  final Map<String, Activity> _edited = {};

  // Master reminder switch. Enabled by default.
  bool _remindersEnabled = true;

  /// The master switch for all reminders.
  bool get remindersEnabled => _remindersEnabled;

  /// Changes the master reminder switch.
  void setRemindersEnabled(bool value) {
    _remindersEnabled = value;
    notifyListeners();
  }

  /// Deletes every activity, one-time activity, done-mark and per-date edit.
  /// The reminders on/off switch is kept.
  void clearAll() {
    _weekly.clear();
    _oneTime.clear();
    _statuses.clear();
    _hidden.clear();
    _edited.clear();
    notifyListeners();
  }

  /// Converts a date into YYYY-MM-DD format.
  static String _dateKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // --------------------------------------------------
  // WEEKLY SCHEDULE
  // --------------------------------------------------

  /// Returns activities for one weekday, sorted by start time.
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

  /// Updates an existing weekly activity.
  void update(int weekday, Activity activity) {
    final list = _weekly[weekday];
    if (list == null) return;

    final i = list.indexWhere((a) => a.id == activity.id);
    if (i == -1) return;

    list[i] = activity;
    notifyListeners();
  }

  /// Removes an activity from a weekday.
  void remove(int weekday, String id) {
    _weekly[weekday]?.removeWhere((a) => a.id == id);
    notifyListeners();
  }

  // --------------------------------------------------
  // DATE-BASED SCHEDULE
  // --------------------------------------------------

  /// Returns everything happening on a particular date.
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

  /// Adds an activity to one date only.
  void addOneTime(DateTime date, Activity activity) {
    _oneTime.putIfAbsent(_dateKey(date), () => []).add(activity);
    notifyListeners();
  }

  /// Changes an activity's status for one date.
  void setStatus(
    DateTime date,
    String activityId,
    ActivityStatus status,
  ) {
    _statuses['${_dateKey(date)}|$activityId'] = status;
    notifyListeners();
  }

  /// Edits an activity for one date only.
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

  /// Removes an activity from one date only.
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

  /// Checks whether a date has changes to its weekly schedule.
  bool hasOverrides(DateTime date) {
    final prefix = '${_dateKey(date)}|';

    return _hidden.any((k) => k.startsWith(prefix)) ||
        _edited.keys.any((k) => k.startsWith(prefix));
  }

  /// Restores the original weekly schedule for a date.
  void resetDate(DateTime date) {
    final prefix = '${_dateKey(date)}|';

    _hidden.removeWhere((k) => k.startsWith(prefix));
    _edited.removeWhere((k, _) => k.startsWith(prefix));

    notifyListeners();
  }

  // --------------------------------------------------
  // COPY WEEKDAY
  // --------------------------------------------------

  /// Copies activities from one weekday to other weekdays.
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
            reminders: a.reminders,
          ),
        );
      }
    }

    notifyListeners();
  }

  // --------------------------------------------------
  // PERMANENT LOCAL STORAGE
  // --------------------------------------------------

  static const _storageKey = 'tempo_data_v1';

  /// Automatically saves data whenever the store changes.
  @override
  void notifyListeners() {
    super.notifyListeners();
    _save();
  }

  /// Converts the complete schedule into JSON data.
  Map<String, dynamic> _toJson() => {
        'weekly': {
          for (final e in _weekly.entries)
            '${e.key}': [
              for (final a in e.value) a.toJson(),
            ],
        },
        'oneTime': {
          for (final e in _oneTime.entries)
            e.key: [
              for (final a in e.value) a.toJson(),
            ],
        },
        'statuses': {
          for (final e in _statuses.entries) e.key: e.value.name,
        },
        'remindersEnabled': _remindersEnabled,
        'hidden': _hidden.toList(),
        'edited': {
          for (final e in _edited.entries) e.key: e.value.toJson(),
        },
      };

  /// Converts saved JSON data into Activity objects.
  List<Activity> _activitiesFrom(Object? raw) => [
        for (final item in (raw as List<dynamic>? ?? []))
          Activity.fromJson(item as Map<String, dynamic>),
      ];

  /// Saves the current schedule to local storage.
  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        _storageKey,
        jsonEncode(_toJson()),
      );
    } catch (e) {
      debugPrint('Could not save Tempo data: $e');
    }
  }

  /// Loads the saved timetable when the application starts.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_storageKey);

      // First launch: keep the temporary sample data.
      if (text == null) return;

      final data = jsonDecode(text) as Map<String, dynamic>;

      // Restore the master reminder setting.
      // Older saved data defaults to enabled.
      _remindersEnabled = data['remindersEnabled'] as bool? ?? true;

      _weekly.clear();

      final weekly = data['weekly'] as Map<String, dynamic>? ?? {};

      for (final e in weekly.entries) {
        _weekly[int.parse(e.key)] = _activitiesFrom(e.value);
      }

      _oneTime.clear();

      final oneTime = data['oneTime'] as Map<String, dynamic>? ?? {};

      for (final e in oneTime.entries) {
        _oneTime[e.key] = _activitiesFrom(e.value);
      }

      _statuses.clear();

      final statuses = data['statuses'] as Map<String, dynamic>? ?? {};

      for (final e in statuses.entries) {
        _statuses[e.key] = ActivityStatus.values.byName(
          e.value as String,
        );
      }

      _hidden
        ..clear()
        ..addAll(
          (data['hidden'] as List<dynamic>? ?? []).cast<String>(),
        );

      _edited.clear();

      final edited = data['edited'] as Map<String, dynamic>? ?? {};

      for (final e in edited.entries) {
        _edited[e.key] = Activity.fromJson(
          e.value as Map<String, dynamic>,
        );
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Could not load saved Tempo data: $e');
    }
  }
}

/// The one shared copy of the schedule used by all pages.
final scheduleStore = ScheduleStore();
