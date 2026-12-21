import 'calendar_models.dart';

class CalendarSnapshot {
  CalendarSnapshot(
      {required DateTime cycleStart,
      this.cycleLength = 28,
      this.periodLength = 5,
      List<WorkCalendarEvent> workEvents = const [],
      List<WorkoutCalendarEvent> workouts = const [],
      List<PeriodLog> periodLogs = const []})
      : cycleStart = calendarDateOnly(cycleStart),
        workEvents = List.unmodifiable(workEvents),
        workouts = List.unmodifiable(workouts),
        periodLogs = List.unmodifiable(periodLogs);
  final DateTime cycleStart;
  final int cycleLength;
  final int periodLength;
  final List<WorkCalendarEvent> workEvents;
  final List<WorkoutCalendarEvent> workouts;
  final List<PeriodLog> periodLogs;

  CalendarSnapshot copyWith(
          {DateTime? cycleStart,
          List<WorkCalendarEvent>? workEvents,
          List<WorkoutCalendarEvent>? workouts,
          List<PeriodLog>? periodLogs}) =>
      CalendarSnapshot(
        cycleStart: cycleStart ?? this.cycleStart,
        cycleLength: cycleLength,
        periodLength: periodLength,
        workEvents: workEvents ?? this.workEvents,
        workouts: workouts ?? this.workouts,
        periodLogs: periodLogs ?? this.periodLogs,
      );

  Map<String, dynamic> toJson() => {
        'cycleStart': calendarDateKey(cycleStart),
        'cycleLength': cycleLength,
        'periodLength': periodLength,
        'workEvents': workEvents.map((event) => event.toJson()).toList(),
        'workouts': workouts.map((workout) => workout.toJson()).toList(),
        'periodLogs': periodLogs.map((log) => log.toJson()).toList(),
      };
  factory CalendarSnapshot.fromJson(Map<String, dynamic> json) {
    final cycleLength = json['cycleLength'] as int;
    final periodLength = json['periodLength'] as int;
    if (cycleLength <= 0 || periodLength <= 0 || periodLength > cycleLength) {
      throw const FormatException('Invalid cycle settings');
    }
    return CalendarSnapshot(
      cycleStart: DateTime.parse(json['cycleStart'] as String),
      cycleLength: cycleLength,
      periodLength: periodLength,
      workEvents: (json['workEvents'] as List)
          .map((item) =>
              WorkCalendarEvent.fromJson(item as Map<String, dynamic>))
          .toList(),
      workouts: (json['workouts'] as List)
          .map((item) =>
              WorkoutCalendarEvent.fromJson(item as Map<String, dynamic>))
          .toList(),
      periodLogs: (json['periodLogs'] as List)
          .map((item) => PeriodLog.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  CalendarSnapshot withoutSampleData() => CalendarSnapshot(
      cycleStart: cycleStart,
      cycleLength: cycleLength,
      periodLength: periodLength,
      workEvents:
          workEvents.where((event) => !event.id.startsWith('sample-')).toList(),
      workouts:
          workouts.where((event) => !event.id.startsWith('sample-')).toList(),
      periodLogs: periodLogs);
}
