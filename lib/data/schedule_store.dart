import 'package:flutter/foundation.dart';
import '../models/activity.dart';

/// Holds the weekly timetable: one list of activities per weekday.
/// Weekdays use Dart's numbers: Monday = 1 ... Sunday = 7.
class ScheduleStore extends ChangeNotifier {
  // TEMPORARY sample data. Later this is loaded from the saved schedule.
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

  /// The activities for one weekday, sorted by start time.
  List<Activity> forWeekday(int weekday) {
    final list = [...?_weekly[weekday]];
    list.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return list;
  }
}

/// The one shared copy of the schedule used by all pages.
final scheduleStore = ScheduleStore();