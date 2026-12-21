import 'package:material_ui/material_ui.dart';

import '../workout/workout_tracking.dart';

class WorkCalendarEvent {
  const WorkCalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.startMinute,
    required this.endMinute,
    required this.reminderMinutes,
    required this.location,
    required this.category,
  });

  final String id;
  final String title;
  final DateTime date;
  final int startMinute;
  final int endMinute;
  final int reminderMinutes;
  final String location;
  final String category;

  TimeOfDay get startTime =>
      TimeOfDay(hour: startMinute ~/ 60, minute: startMinute % 60);
  TimeOfDay get endTime =>
      TimeOfDay(hour: endMinute ~/ 60, minute: endMinute % 60);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': calendarDateKey(date),
        'startMinute': startMinute,
        'endMinute': endMinute,
        'reminderMinutes': reminderMinutes,
        'location': location,
        'category': category,
      };

  factory WorkCalendarEvent.fromJson(Map<String, dynamic> json) {
    final start = json['startMinute'] as int;
    final end = json['endMinute'] as int;
    final reminder = json['reminderMinutes'] as int;
    if (start < 0 || start >= 1440 || end < 0 || end >= 1440 || reminder < 0) {
      throw const FormatException('Invalid event time');
    }
    return WorkCalendarEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      date: DateTime.parse(json['date'] as String),
      startMinute: json['startMinute'] as int,
      endMinute: json['endMinute'] as int,
      reminderMinutes: json['reminderMinutes'] as int,
      location: json['location'] as String,
      category: json['category'] as String,
    );
  }
}

class WorkoutCalendarEvent {
  const WorkoutCalendarEvent({
    required this.id,
    required this.date,
    required this.type,
    required this.durationMinutes,
    required this.distanceKm,
    required this.calories,
    required this.intensity,
    required this.notes,
    this.tracking,
  });

  final String id;
  final DateTime date;
  final String type;
  final int durationMinutes;
  final double distanceKm;
  final int calories;
  final String intensity;
  final String notes;
  final WorkoutTracking? tracking;

  IconData get icon {
    switch (type) {
      case 'Cycling':
        return Icons.directions_bike_outlined;
      case 'Gym':
        return Icons.fitness_center_outlined;
      case 'Walking':
        return Icons.directions_walk_rounded;
      case 'Yoga':
        return Icons.self_improvement_rounded;
      default:
        return Icons.directions_run_rounded;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': calendarDateKey(date),
        'type': type,
        'durationMinutes': durationMinutes,
        'distanceKm': distanceKm,
        'calories': calories,
        'intensity': intensity,
        'notes': notes,
        if (tracking != null) 'tracking': tracking!.toJson(),
      };

  factory WorkoutCalendarEvent.fromJson(Map<String, dynamic> json) {
    final duration = json['durationMinutes'] as int;
    final distance = json['distanceKm'] as num;
    final calories = json['calories'] as int;
    if (duration <= 0 || !distance.isFinite || distance < 0 || calories < 0) {
      throw const FormatException('Invalid workout values');
    }
    return WorkoutCalendarEvent(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      type: json['type'] as String,
      durationMinutes: json['durationMinutes'] as int,
      distanceKm: (json['distanceKm'] as num).toDouble(),
      calories: json['calories'] as int,
      intensity: json['intensity'] as String,
      notes: json['notes'] as String,
      tracking: switch (json['tracking']) {
        final Map<String, dynamic> value => WorkoutTracking.fromJson(value),
        _ => null,
      },
    );
  }
}

class PeriodLog {
  PeriodLog({
    required this.date,
    required List<String> symptoms,
    required this.mood,
    required this.cramps,
    required this.flow,
    required this.energy,
    required this.notes,
    this.startsPeriod = false,
  }) : symptoms = List.unmodifiable(symptoms);

  final DateTime date;
  final List<String> symptoms;
  final String mood;
  final int cramps;
  final String flow;
  final int energy;
  final String notes;
  final bool startsPeriod;

  bool get hasBleeding => startsPeriod || flow != 'None';

  Map<String, dynamic> toJson() => {
        'date': calendarDateKey(date),
        'symptoms': symptoms,
        'mood': mood,
        'cramps': cramps,
        'flow': flow,
        'energy': energy,
        'notes': notes,
        if (startsPeriod) 'startsPeriod': true,
      };

  factory PeriodLog.fromJson(Map<String, dynamic> json) {
    return PeriodLog(
      date: DateTime.parse(json['date'] as String),
      symptoms: List<String>.from(json['symptoms'] as List<dynamic>),
      mood: json['mood'] as String,
      cramps: json['cramps'] as int,
      flow: json['flow'] as String,
      energy: json['energy'] as int,
      notes: json['notes'] as String,
      startsPeriod: json['startsPeriod'] == true,
    );
  }
}

class WeatherInsight {
  const WeatherInsight({
    required this.temperature,
    required this.precipitation,
    required this.windKph,
    required this.uv,
    required this.condition,
    required this.icon,
    required this.activityAdvice,
    required this.isGoodForOutdoorActivity,
  });

  final int temperature;
  final int precipitation;
  final int windKph;
  final int uv;
  final String condition;
  final IconData icon;
  final String activityAdvice;
  final bool isGoodForOutdoorActivity;
}

DateTime calendarDateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String calendarDateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

bool sameCalendarDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

// Local midnights are not always 24 hours apart across daylight saving changes.
int calendarDaysBetween(DateTime start, DateTime end) =>
    DateTime.utc(end.year, end.month, end.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
