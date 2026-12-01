import 'calendar_models.dart';

/// Values that can be derived from recorded data without inventing measurements.
class HomeOverview {
  HomeOverview(
      {required Duration sleep,
      required List<WorkCalendarEvent> events,
      required DateTime now,
      required this.workoutsToday})
      : sleepLabel = sleep <= Duration.zero
            ? '—'
            : '${sleep.inHours} h ${sleep.inMinutes.remainder(60).toString().padLeft(2, '0')} min',
        nextEvent = _nextEvent(events, now);
  final String sleepLabel;
  final int workoutsToday;
  final WorkCalendarEvent? nextEvent;

  static WorkCalendarEvent? _nextEvent(
      List<WorkCalendarEvent> events, DateTime now) {
    final minute = now.hour * 60 + now.minute;
    final upcoming = events
        .where((event) =>
            sameCalendarDay(event.date, now) &&
            (event.endMinute > minute || event.endMinute < event.startMinute))
        .toList()
      ..sort((a, b) => a.startMinute.compareTo(b.startMinute));
    return upcoming.isEmpty ? null : upcoming.first;
  }
}
