import 'dart:convert';
import 'focus_flora_models.dart';

class FocusSnapshot {
  FocusSnapshot(
      {this.selectedArea = 'work',
      this.weeklySummaryArea = 'all',
      this.todayMinutes = 0,
      this.currentStreak = 0,
      this.sessionsCompleted = 0,
      this.totalMinutes = 0,
      Map<String, int> minutesByArea = const {},
      Map<String, int> sessionsByArea = const {},
      List<int> weeklyMinutes = const [0, 0, 0, 0, 0, 0, 0],
      List<String> discoveredPlantIds = const [],
      Map<String, int> plantMinutes = const {},
      List<FocusSession> sessions = const []})
      : minutesByArea = Map.unmodifiable(minutesByArea),
        sessionsByArea = Map.unmodifiable(sessionsByArea),
        weeklyMinutes = List.unmodifiable(weeklyMinutes),
        discoveredPlantIds = List.unmodifiable(discoveredPlantIds),
        plantMinutes = Map.unmodifiable(plantMinutes),
        sessions = List.unmodifiable(sessions);
  final String selectedArea;
  final String weeklySummaryArea;
  final int todayMinutes, currentStreak, sessionsCompleted, totalMinutes;
  final Map<String, int> minutesByArea, sessionsByArea, plantMinutes;
  final List<int> weeklyMinutes;
  final List<String> discoveredPlantIds;
  final List<FocusSession> sessions;

  Map<String, dynamic> toJson() => {
        'selectedArea': selectedArea, 'weeklySummaryArea': weeklySummaryArea,
        // Retain the established v2 layout so existing device imports still work.
        'minutesByArea': jsonEncode(minutesByArea),
        'sessionsByArea': jsonEncode(sessionsByArea),
        'todayMinutes': todayMinutes, 'currentStreak': currentStreak,
        'sessionsCompleted': sessionsCompleted, 'totalMinutes': totalMinutes,
        'weeklyMinutes': weeklyMinutes,
        'discoveredPlantIds': discoveredPlantIds, 'plantMinutes': plantMinutes,
        'sessions': sessions
            .map((session) => {
                  'id': session.id,
                  'startedAt': session.startedAt.toUtc().toIso8601String(),
                  'durationMinutes': session.durationMinutes,
                  'completed': session.completed,
                  'plantId': session.plantId,
                  'countryId': session.countryId,
                  'focusAreaId': session.focusAreaId,
                })
            .toList(),
      };

  factory FocusSnapshot.fromJson(Map<String, dynamic> json) {
    int count(Object? value) {
      if (value == null) return 0;
      if (value is! int || value < 0 || value > 9007199254740991) {
        throw const FormatException('Invalid focus count');
      }
      return value;
    }

    String string(Object? value, String fallback) {
      if (value == null) return fallback;
      if (value is! String) throw const FormatException('Invalid focus field');
      return value;
    }

    Map<String, int> values(Object? raw) {
      if (raw == null) return {};
      final map = raw is String ? jsonDecode(raw) : raw;
      if (map is! Map<String, dynamic>) {
        throw const FormatException('Invalid focus totals');
      }
      return map.map((key, value) => MapEntry(key, count(value)));
    }

    final weekly = json['weeklyMinutes'] as List? ?? [0, 0, 0, 0, 0, 0, 0];
    if (weekly.length != 7) throw const FormatException('Invalid focus week');
    final discovered = json['discoveredPlantIds'] as List? ?? [];
    if (discovered.any((id) => id is! String)) {
      throw const FormatException('Invalid discovered plants');
    }
    final sessions = <FocusSession>[];
    for (final raw in json['sessions'] as List? ?? []) {
      final item = raw as Map<String, dynamic>;
      final completed = item['completed'];
      if (completed is! bool) {
        throw const FormatException('Invalid focus session');
      }
      final started = DateTime.parse(item['startedAt'] as String).toLocal();
      final durationMinutes = count(item['durationMinutes']);
      final duration = Duration(minutes: durationMinutes);
      if (duration.inMinutes != durationMinutes) {
        throw const FormatException('Invalid focus duration');
      }
      try {
        started.add(duration);
      } on RangeError {
        throw const FormatException('Invalid focus end time');
      }
      sessions.add(FocusSession(
          id: item['id'] as String,
          startedAt: started,
          durationMinutes: durationMinutes,
          completed: completed,
          plantId: item['plantId'] as String,
          countryId: item['countryId'] as String,
          focusAreaId: string(item['focusAreaId'], 'work')));
    }
    return FocusSnapshot(
        selectedArea: string(json['selectedArea'], 'work'),
        weeklySummaryArea: string(json['weeklySummaryArea'], 'all'),
        todayMinutes: count(json['todayMinutes']),
        currentStreak: count(json['currentStreak']),
        sessionsCompleted: count(json['sessionsCompleted']),
        totalMinutes: count(json['totalMinutes']),
        minutesByArea: values(json['minutesByArea']),
        sessionsByArea: values(json['sessionsByArea']),
        weeklyMinutes: weekly.map(count).toList(),
        discoveredPlantIds: discovered.cast<String>(),
        plantMinutes: values(json['plantMinutes']),
        sessions: sessions);
  }
}
