import 'package:health/health.dart';

import '../../models/health/metric_history.dart';
import 'apple_health_export.dart';

({
  Map<DateTime, int> stepCounts,
  List<int> weeklyCalories,
  List<int> weeklyFloors,
  int exerciseMinutes,
  double distanceKm,
  int activeDays,
  int streakDays,
}) summarizeImportedActivity(List<HealthDataPoint> points, DateTime day) {
  final dates = recentMetricDates(day);
  final steps =
      points.where((point) => point.type == HealthDataType.STEPS).toList();
  final stepCounts = <DateTime, int>{};
  for (final date in dates) {
    final count = importedStepCount(steps, date);
    if (count != null) stepCounts[date] = count;
  }

  List<double> totals(HealthDataType type) {
    final samples = points.where((point) => point.type == type).toList();
    return dates
        .map((date) => importedActivityTotal(samples, date) ?? 0)
        .toList();
  }

  var streakDays = 0;
  final streakDates = (stepCounts[dates.last] ?? 0) > 0
      ? dates.reversed
      : dates.take(dates.length - 1).toList().reversed;
  for (final date in streakDates) {
    if ((stepCounts[date] ?? 0) <= 0) break;
    streakDays++;
  }

  return (
    stepCounts: stepCounts,
    weeklyCalories: totals(HealthDataType.ACTIVE_ENERGY_BURNED)
        .map((value) => value.round())
        .toList(),
    weeklyFloors: totals(HealthDataType.FLIGHTS_CLIMBED)
        .map((value) => value.round())
        .toList(),
    exerciseMinutes: totals(HealthDataType.EXERCISE_TIME).last.round(),
    distanceKm: totals(HealthDataType.DISTANCE_WALKING_RUNNING).last / 1000,
    activeDays: stepCounts.values.where((count) => count > 0).length,
    streakDays: streakDays,
  );
}
