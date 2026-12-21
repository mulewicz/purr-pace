import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../models/health/metric_history.dart';

/// Missing days are represented by null, separately from a recorded zero.
class StepsHistoryChart extends StatelessWidget {
  StepsHistoryChart(
      {required List<int?> values, required List<DateTime> dates, super.key})
      : assert(values.isNotEmpty && values.length == dates.length),
        assert(values.every((value) => value == null || value >= 0)),
        values = List.unmodifiable(values),
        dates = List.unmodifiable(dates);
  factory StepsHistoryChart.today(
          {required int steps, required DateTime now, Key? key}) =>
      StepsHistoryChart(
          key: key,
          values: [null, null, null, null, null, null, steps],
          dates: recentMetricDates(now));
  final List<int?> values;
  final List<DateTime> dates;

  @override
  Widget build(BuildContext context) {
    final maximum = values.fold<int>(1,
        (maximum, value) => value != null && value > maximum ? value : maximum);
    return Column(children: [
      if (values.any((value) => value == null))
        Text(
            values.every((value) => value == null)
                ? 'No step data available.'
                : 'Some days have no step data.',
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
            textAlign: TextAlign.center),
      const SizedBox(height: 12),
      Expanded(
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (index) {
                final value = values[index];
                final date = dates[index];
                final label =
                    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
                return Expanded(
                    child: Semantics(
                  label:
                      '${date.day}.${date.month}.${date.year}: ${value == null ? 'No step data' : '$value steps'}',
                  excludeSemantics: true,
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        FittedBox(
                            child: Text(value?.toString() ?? '—',
                                style: TextStyle(
                                    color: context.appMutedText,
                                    fontSize: 10))),
                        const SizedBox(height: 6),
                        Container(
                            height: value == null ? 1 : 85 * value / maximum,
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                                color: value == null
                                    ? context.appLine
                                    : AppColors.green,
                                borderRadius: BorderRadius.circular(6))),
                        const SizedBox(height: 8),
                        Text(label,
                            style: TextStyle(
                                color: context.appMutedText, fontSize: 11)),
                      ]),
                ));
              }))),
    ]);
  }
}
