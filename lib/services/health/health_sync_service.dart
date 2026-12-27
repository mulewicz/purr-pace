import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:health/health.dart';
import 'package:http/http.dart' as http;

Uri get healthSyncEndpoint => Uri.base.resolve('/api/apple-health/sync');

Future<Map<String, dynamic>> healthSyncRequest(
    String method, String userId) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null || user.uid != userId) {
    throw StateError('Sign in before connecting HealthySync.');
  }
  final token = await user.getIdToken();
  if (token == null) {
    throw StateError('Sign in again before connecting HealthySync.');
  }
  final request = http.Request(method, healthSyncEndpoint)
    ..headers['Authorization'] = 'Bearer $token';
  final client = http.Client();
  try {
    final response = await client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Could not reach Purr & Pace sync.');
    }
    return response.body.isEmpty
        ? {}
        : jsonDecode(response.body) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

List<HealthDataPoint> healthSyncPoints(List<dynamic> records) {
  final points = <HealthDataPoint>[];
  for (final record in records.cast<Map<String, dynamic>>()) {
    final value = record['value'] as num;
    final type = switch (record['type']) {
      'step_count' => HealthDataType.STEPS,
      'active_energy_burned' => HealthDataType.ACTIVE_ENERGY_BURNED,
      'distance_walking_running' => HealthDataType.DISTANCE_WALKING_RUNNING,
      'flights_climbed' => HealthDataType.FLIGHTS_CLIMBED,
      'apple_exercise_time' => HealthDataType.EXERCISE_TIME,
      'respiratory_rate' => HealthDataType.RESPIRATORY_RATE,
      'heart_rate' => HealthDataType.HEART_RATE,
      'resting_heart_rate' => HealthDataType.RESTING_HEART_RATE,
      'sleep_analysis' => switch (value) {
          1 => HealthDataType.SLEEP_ASLEEP,
          2 => HealthDataType.SLEEP_AWAKE,
          3 => HealthDataType.SLEEP_LIGHT,
          4 => HealthDataType.SLEEP_DEEP,
          5 => HealthDataType.SLEEP_REM,
          _ => null,
        },
      _ => null,
    };
    if (type == null) continue;
    final source = record['source'] as String;
    points.add(HealthDataPoint(
      uuid: record['id'] as String,
      value: NumericHealthValue(numericValue: value),
      type: type,
      unit: switch (type) {
        HealthDataType.HEART_RATE ||
        HealthDataType.RESTING_HEART_RATE =>
          HealthDataUnit.BEATS_PER_MINUTE,
        HealthDataType.ACTIVE_ENERGY_BURNED => HealthDataUnit.KILOCALORIE,
        HealthDataType.DISTANCE_WALKING_RUNNING => HealthDataUnit.METER,
        HealthDataType.RESPIRATORY_RATE =>
          HealthDataUnit.RESPIRATIONS_PER_MINUTE,
        HealthDataType.EXERCISE_TIME => HealthDataUnit.MINUTE,
        _ => HealthDataUnit.COUNT,
      },
      dateFrom: DateTime.fromMillisecondsSinceEpoch(record['start'] as int),
      dateTo: DateTime.fromMillisecondsSinceEpoch(record['end'] as int),
      sourcePlatform: HealthPlatformType.appleHealth,
      sourceDeviceId: '',
      sourceId: source,
      sourceName: source,
    ));
  }
  return points;
}

// Keep adjacent stages from one device on the local day of waking.
Map<DateTime, List<HealthDataPoint>> sleepByWakeDay(
    Iterable<HealthDataPoint> sleep) {
  final sources = <String, List<HealthDataPoint>>{};
  for (final point in sleep) {
    sources.putIfAbsent(point.sourceId, () => []).add(point);
  }
  final nights = <DateTime, List<HealthDataPoint>>{};
  for (final stages in sources.values) {
    stages.sort((a, b) => a.dateFrom.compareTo(b.dateFrom));
    final session = <HealthDataPoint>[];
    DateTime? end;
    void flush(DateTime wake) {
      final day = DateTime(wake.year, wake.month, wake.day);
      nights.putIfAbsent(day, () => []).addAll(session);
      session.clear();
    }

    for (final stage in stages) {
      if (end != null &&
          stage.dateFrom.difference(end) > const Duration(minutes: 90)) {
        flush(end);
      }
      session.add(stage);
      if (end == null || stage.dateTo.isAfter(end)) end = stage.dateTo;
    }
    if (end != null) flush(end);
  }
  return nights;
}
