import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/health_provider.dart';
import 'package:health_tracker_ui/screens/calendar_screen.dart';
import 'package:health_tracker_ui/widgets/calendar/calendar_month_grid.dart';
import 'package:health_tracker_ui/widgets/calendar/calendar_presentation.dart';
import 'package:health_tracker_ui/widgets/calendar/cycle_summary_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('month cells preserve all local dates around daylight saving changes',
      () {
    for (final month in [
      DateTime(2026, 3),
      DateTime(2026, 10),
      DateTime(2028, 2)
    ]) {
      final cells = calendarMonthDays(month);
      final days = cells.whereType<DateTime>().toList();
      final count = DateTime(month.year, month.month + 1, 0).day;
      expect(cells.length % 7, 0);
      expect(cells.indexOf(days.first), days.first.weekday % 7);
      expect(days.map((day) => day.day), List.generate(count, (i) => i + 1));
      expect(days.every((day) => day.hour == 0 && day.month == month.month),
          isTrue);
    }
  });

  for (final kind in CalendarKind.values) {
    testWidgets('$kind month grid selects dates and exposes navigation actions',
        (tester) async {
      final data = CalendarDataProvider();
      addTearDown(data.dispose);
      await data.ready;
      DateTime? selected;
      var previous = 0, next = 0, expanded = 0;
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: CalendarMonthGrid(
        month: DateTime(2028, 2),
        selectedDate: DateTime(2028, 2, 1),
        kind: kind,
        data: data,
        onPrevious: () => previous++,
        onNext: () => next++,
        onSelect: (date) => selected = date,
        onExpand: () => expanded++,
      ))));
      expect(find.text('February 2028'), findsOneWidget);
      expect(find.byType(CalendarDayCell), findsNWidgets(29));
      await tester.tap(find.text('29'));
      expect(selected, DateTime(2028, 2, 29));
      await tester.tap(find.byTooltip('Previous month'));
      await tester.tap(find.byTooltip('Next month'));
      await tester.tap(find.byTooltip('Open full-screen calendar'));
      expect([previous, next, expanded], [1, 1, 1]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('full-screen calendar navigates across year and selects a day',
      (tester) async {
    final data = CalendarDataProvider();
    final health = HealthProvider();
    addTearDown(data.dispose);
    addTearDown(health.dispose);
    await data.ready;
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: data),
          ChangeNotifierProvider.value(value: health),
        ],
        child: MaterialApp(
            home: FullScreenCalendarScreen(
          initialMonth: DateTime(2026, 12),
          initialDate: DateTime(2026, 12, 1),
          kind: CalendarKind.work,
        ))));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    final selected = tester
        .widgetList<CalendarDayCell>(find.byType(CalendarDayCell))
        .where((day) => day.selected);
    expect(selected.single.date, DateTime(2027, 1, 15));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('cycle card preserves both edit and log actions', (tester) async {
    var edits = 0, logs = 0;
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CycleSummaryCard(
      cycleDay: 12,
      daysUntilNext: 16,
      expectedDate: DateTime(2026, 11, 22),
      cycleLength: 28,
      periodLength: 5,
      onLog: () => logs++,
      onCycleStart: () => edits++,
    ))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit cycle'));
    await tester.tap(find.text('Log today'));
    expect([edits, logs], [1, 1]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
