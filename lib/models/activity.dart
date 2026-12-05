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

enum ActivityStatus { pending, completed, missed }

/// The reminder choices offered in the form, as minutes before the start.
/// 0 means "at the start time".
const reminderChoices = [0, 5, 10, 15, 30, 60];

String reminderLabel(int minutes) {
  if (minutes == 0) return 'At start';
  if (minutes == 60) return '1 hour before';
  return '$minutes min before';
}

class Activity {
  const Activity({
    required this.id,
    required this.title,
    required this.category,
    required this.startMinutes,
    required this.endMinutes,
    this.status = ActivityStatus.pending,
    this.reminders = const [15, 0],
  });

  final String id;
  final String title;
  final ActivityCategory category;

  /// Minutes since midnight, e.g. 5:30 PM = 17 * 60 + 30 = 1050.
  final int startMinutes;
  final int endMinutes;
  final ActivityStatus status;

  /// When to remind, as minutes before the start (0 = at the start).
  final List<int> reminders;

  Activity copyWith({ActivityStatus? status, List<int>? reminders}) {
    return Activity(
      id: id,
      title: title,
      category: category,
      startMinutes: startMinutes,
      endMinutes: endMinutes,
      status: status ?? this.status,
      reminders: reminders ?? this.reminders,
    );
  }

  /// Turns this activity into simple data that can be saved as text.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'start': startMinutes,
        'end': endMinutes,
        'reminders': reminders,
      };

  /// Rebuilds an activity from saved data.
  /// Activities saved before reminders existed get no reminders.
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
      reminders:
          (json['reminders'] as List<dynamic>?)?.cast<int>() ?? const <int>[],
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