import 'local_health_state.dart' show maxExactHealthInteger;
import 'metric_history.dart';

class StepHistoryReadResult {
  StepHistoryReadResult(
      {required DateTime asOf,
      required List<int?> counts,
      Set<DateTime> failedDates = const {}})
      : asOf = asOf.toLocal(),
        counts = List.unmodifiable(counts),
        failedDates = Set.unmodifiable(failedDates) {
    if (counts.length != 7 ||
        counts.any((value) =>
            value != null && (value < 0 || value > maxExactHealthInteger))) {
      throw const FormatException('Invalid daily step totals');
    }
  }
  final DateTime asOf;
  final List<int?> counts;
  final Set<DateTime> failedDates;
  List<DateTime> get dates => recentMetricDates(asOf);
  bool get hasErrors => failedDates.isNotEmpty;
}
