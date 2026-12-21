import 'dart:math' as math;

import 'calendar_models.dart';

typedef PeriodForecast = ({DateTime earliest, DateTime latest});
typedef PeriodPattern = ({String symptom, int cycles, int loggedCycles});

class PeriodHistory {
  PeriodHistory(Iterable<PeriodLog> logs) : _logs = logs.toList() {
    starts = [
      for (final log in _logs)
        if (log.startsPeriod) calendarDateOnly(log.date),
    ]..sort();
  }

  final List<PeriodLog> _logs;
  late final List<DateTime> starts;

  static DateTime offset(DateTime date, int days) =>
      DateTime(date.year, date.month, date.day + days);

  DateTime? lastStart(DateTime today) =>
      starts.reversed.where((start) => !start.isAfter(today)).firstOrNull;

  List<int> recentLengths(DateTime today) {
    final recorded = starts.where((date) => !date.isAfter(today)).toList();
    return [
      for (var i = 1; i < recorded.length; i++)
        calendarDaysBetween(recorded[i - 1], recorded[i]),
    ].reversed.where((days) => days > 0).take(6).toList();
  }

  PeriodForecast? forecast(DateTime today) {
    final start = lastStart(today);
    final lengths = recentLengths(today);
    if (start == null || lengths.isEmpty) return null;
    return (
      earliest: offset(start, math.max(1, lengths.reduce(math.min) - 2)),
      latest: offset(start, lengths.reduce(math.max) + 2),
    );
  }

  bool isForecastDay(DateTime date, DateTime today, int periodLength) {
    final day = calendarDateOnly(date);
    final now = calendarDateOnly(today);
    final range = forecast(now);
    return range != null &&
        !range.latest.isBefore(now) &&
        !day.isBefore(now) &&
        !day.isBefore(range.earliest) &&
        day.isBefore(offset(range.latest, periodLength));
  }

  List<PeriodPattern> patterns(DateTime today) {
    final recent = starts.where((date) => !date.isAfter(today)).toList();
    final counts = <String, int>{};
    var loggedCycles = 0;
    for (var i = math.max(1, recent.length - 3); i < recent.length; i++) {
      final end = recent[i];
      final start = recent[i - 1];
      final entries = _logs.where((log) {
        final date = calendarDateOnly(log.date);
        final days = calendarDaysBetween(date, end);
        return date.isAfter(start) &&
            days >= 1 &&
            days <= 5 &&
            !log.startsPeriod;
      }).toList();
      if (entries.isEmpty) continue;
      loggedCycles++;
      final symptoms = {for (final entry in entries) ...entry.symptoms};
      for (final symptom in symptoms) {
        counts.update(symptom, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final count = b.value.compareTo(a.value);
        return count == 0 ? a.key.compareTo(b.key) : count;
      });
    return [
      for (final item in sorted.take(3))
        (symptom: item.key, cycles: item.value, loggedCycles: loggedCycles),
    ];
  }
}
