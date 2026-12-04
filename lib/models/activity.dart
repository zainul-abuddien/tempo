
import 'package:material_ui/material_ui.dart';

/// Categories give each activity a label and a colour.
/// To add a new category later, add one line here.
enum ActivityCategory {
  general('General', Color(0xFFB794F6)),
  fitness('Fitness / Gym', Color(0xFFF97316));

  const ActivityCategory(this.label, this.color);

  final String label;
  final Color color;
}

/// Status of an activity.
enum ActivityStatus {
  pending,
  completed,
  missed,
}

class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.startMinutes,
    required this.endMinutes,
    this.status = ActivityStatus.pending,
  });

  final String id;
  final String title;
  final ActivityCategory category;

  /// Minutes since midnight, e.g. 5:30 PM = 1050.
  final int startMinutes;
  final int endMinutes;

  final ActivityStatus status;

  /// Creates a modified copy of this activity.
  Activity copyWith({
    String? id,
    String? title,
    ActivityCategory? category,
    int? startMinutes,
    int? endMinutes,
    ActivityStatus? status,
  }) {
    return Activity(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      startMinutes: startMinutes ?? this.startMinutes,
      endMinutes: endMinutes ?? this.endMinutes,
      status: status ?? this.status,
    );
  }

  /// Turns this activity into simple data that can be saved as text.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'start': startMinutes,
        'end': endMinutes,
        'status': status.name,
      };

  /// Rebuilds an activity from saved data.
  factory Activity.fromJson(Map<String, dynamic> json) {
    return Activity(
      id: json['id'] as String,
      title: json['title'] as String,
      category: ActivityCategory.values.firstWhere(
        (c) => c.name == json['category'],
        orElse: () => ActivityCategory.general,
      ),
      startMinutes: json['start'] as int,
      endMinutes: json['end'] as int,
      status: ActivityStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => ActivityStatus.pending,
      ),
    );
  }
}

/// Turns minutes since midnight into text like "5:30 PM".
String formatMinutes(int minutes) {
  final hour24 = minutes ~/ 60;
  final minute = minutes % 60;
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final suffix = hour24 < 12 ? 'AM' : 'PM';

  return '$hour12:${minute.toString().padLeft(2, '0')} $suffix';
}

/// TEMPORARY sample data, only so the Dashboard has something to show.
/// Later this is replaced by the real saved schedule.
const sampleToday = [
  Activity(
    id: '1',
    title: 'Morning run',
    category: ActivityCategory.fitness,
    startMinutes: 6 * 60,
    endMinutes: 6 * 60 + 45,
    status: ActivityStatus.completed,
  ),
  Activity(
    id: '2',
    title: 'Plan the day',
    category: ActivityCategory.general,
    startMinutes: 7 * 60 + 30,
    endMinutes: 8 * 60,
    status: ActivityStatus.completed,
  ),
  Activity(
    id: '3',
    title: 'Study block',
    category: ActivityCategory.general,
    startMinutes: 10 * 60,
    endMinutes: 12 * 60,
  ),
  Activity(
    id: '4',
    title: 'Gym: upper body',
    category: ActivityCategory.fitness,
    startMinutes: 17 * 60 + 30,
    endMinutes: 18 * 60 + 30,
  ),
  Activity(
    id: '5',
    title: 'Review notes',
    category: ActivityCategory.general,
    startMinutes: 20 * 60,
    endMinutes: 21 * 60,
  ),
];
