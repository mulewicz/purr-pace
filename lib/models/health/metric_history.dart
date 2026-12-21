List<DateTime> recentMetricDates(DateTime now) =>
    List.unmodifiable(List.generate(
        7, (index) => DateTime(now.year, now.month, now.day - 6 + index)));

List<String> metricWeekdayLabels(DateTime now) => recentMetricDates(now)
    .map((date) => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1])
    .toList(growable: false);
