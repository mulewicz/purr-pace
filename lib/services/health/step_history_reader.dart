import 'package:health/health.dart';

import '../../models/health/local_health_state.dart' show maxExactHealthInteger;
import '../../models/health/metric_history.dart';
import '../../models/health/step_history.dart';

abstract interface class StepHistoryReader {
  Future<StepHistoryReadResult> read(DateTime now);
}

/// Use native daily totals instead of adding overlapping device samples.
/// Sample presence distinguishes an empty/hidden day from a recorded zero.
class AppleHealthStepHistoryReader implements StepHistoryReader {
  AppleHealthStepHistoryReader(
      {required Health health,
      Duration queryTimeout = const Duration(seconds: 15)})
      : _health = health,
        _queryTimeout = queryTimeout;
  final Health _health;
  final Duration _queryTimeout;

  @override
  Future<StepHistoryReadResult> read(DateTime now) async {
    final localNow = now.toLocal();
    final dates = recentMetricDates(localNow);
    final counts = List<int?>.filled(7, null);
    final failed = <DateTime>{};
    List<HealthDataPoint> samples;
    try {
      samples = (await _health.getHealthDataFromTypes(
              types: const [HealthDataType.STEPS],
              startTime: dates.first,
              endTime: localNow).timeout(_queryTimeout))
          .where((point) => point.type == HealthDataType.STEPS)
          .toList();
      for (final sample in samples) {
        final value = sample.value;
        if (value is! NumericHealthValue ||
            !value.numericValue.isFinite ||
            value.numericValue < 0 ||
            value.numericValue > maxExactHealthInteger ||
            sample.dateTo.isBefore(sample.dateFrom)) {
          throw const FormatException('Invalid step sample');
        }
      }
    } catch (_) {
      return StepHistoryReadResult(
          asOf: localNow, counts: counts, failedDates: dates.toSet());
    }
    // Bound concurrent native work: only seven days, processed in date order.
    for (var index = 0; index < dates.length; index++) {
      final start = dates[index];
      final end = index == 6 ? localNow : dates[index + 1];
      if (!end.isAfter(start)) continue;
      final present = samples.any((sample) {
        final from = sample.dateFrom.toLocal(), to = sample.dateTo.toLocal();
        if (from == to) {
          return !from.isBefore(start) &&
              (from.isBefore(end) || (index == 6 && from == end));
        }
        return from.isBefore(end) && to.isAfter(start);
      });
      if (!present) continue;
      try {
        final total = await _health
            .getTotalStepsInInterval(start, end)
            .timeout(_queryTimeout);
        if (total == null || total < 0 || total > maxExactHealthInteger) {
          throw const FormatException('Step total is unavailable');
        }
        counts[index] = total;
      } catch (_) {
        failed.add(start);
      }
    }
    return StepHistoryReadResult(
        asOf: localNow, counts: counts, failedDates: failed);
  }
}
