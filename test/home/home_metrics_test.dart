import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/main.dart';
import 'package:health_tracker_ui/models/home/home_overview.dart';
import 'package:health_tracker_ui/models/health/metric_history.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/screens/metrics/detail_screens.dart';
import 'package:health_tracker_ui/screens/home/home_screens.dart';
import 'package:health_tracker_ui/widgets/common.dart';
import 'package:health_tracker_ui/widgets/home/home_overview_cards.dart';
import 'package:health_tracker_ui/widgets/metrics/steps_history_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

WorkCalendarEvent _event(String id, int start, int end, {DateTime? date}) =>
    WorkCalendarEvent(
        id: id,
        title: id,
        date: date ?? DateTime(2026, 11, 6),
        startMinute: start,
        endMinute: end,
        reminderMinutes: 15,
        location: '',
        category: 'Meeting');

Future<void> _frames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump(const Duration(seconds: 2));
}

Future<void> _mount(WidgetTester tester, Widget screen,
    {HealthProvider? health,
    ProfileProvider? profile,
    CalendarDataProvider? calendar,
    Size size = const Size(360, 640)}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final h = health ?? HealthProvider(),
      p = profile ?? ProfileProvider(),
      c = calendar ?? CalendarDataProvider();
  addTearDown(h.dispose);
  addTearDown(p.dispose);
  addTearDown(c.dispose);
  await Future.wait([h.ready, p.ready, c.ready]);
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: h),
        ChangeNotifierProvider.value(value: p),
        ChangeNotifierProvider.value(value: c),
      ],
      child: MaterialApp(routes: {
        AppRoutes.calendar: (_) => const Scaffold(body: Text('Calendar route')),
        AppRoutes.workoutStart: (_) =>
            const Scaffold(body: Text('Workout route')),
      }, home: Scaffold(body: screen))));
  await _frames(tester);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('home offers Apple Health connection on iOS', (tester) async {
    await _mount(tester, const HomeScreen());

    expect(find.widgetWithText(FilledButton, 'Connect Apple Health'),
        findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  test(
      'overview chooses the first unfinished event without mutating the source',
      () {
    final events = [
      _event('Later', 1000, 1100),
      _event('Finished', 480, 540),
      _event('Next', 700, 760)
    ];
    final overview = HomeOverview(
        sleep: const Duration(hours: 6, minutes: 12),
        events: events,
        now: DateTime(2026, 11, 6, 10),
        workoutsToday: 3);
    expect(overview.nextEvent?.id, 'Next');
    expect(overview.sleepLabel, '6 h 12 min');
    expect(overview.workoutsToday, 3);
    expect(events.map((event) => event.id), ['Later', 'Finished', 'Next']);
  });
  test(
      'overview does not invent an event or sleep duration when records are missing',
      () {
    final overview = HomeOverview(
        sleep: Duration.zero,
        events: [
          _event('Finished', 480, 540),
          _event('Tomorrow', 700, 760, date: DateTime(2026, 11, 7))
        ],
        now: DateTime(2026, 11, 6, 10),
        workoutsToday: 0);
    expect(overview.nextEvent, isNull);
    expect(overview.sleepLabel, '—');
  });
  test('an overnight event remains visible after its start', () {
    expect(
        HomeOverview(
                sleep: Duration.zero,
                events: [_event('Night shift', 1320, 120)],
                now: DateTime(2026, 11, 6, 23),
                workoutsToday: 0)
            .nextEvent
            ?.id,
        'Night shift');
  });

  testWidgets('step history distinguishes missing days from a recorded zero',
      (tester) async {
    final chart = StepsHistoryChart.today(steps: 0, now: DateTime(2026, 3, 30));
    expect(chart.values, [null, null, null, null, null, null, 0]);
    expect(chart.dates.map((date) => date.day), [24, 25, 26, 27, 28, 29, 30]);
    expect(chart.dates.every((date) => date.hour == 0), isTrue);
    expect(() => chart.values.clear(), throwsUnsupportedError);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: SizedBox(height: 220, child: chart))));
    expect(find.text('Some days have no step data.'), findsOneWidget);
    expect(find.bySemanticsLabel('30.3.2026: 0 steps'), findsOneWidget);
    expect(find.bySemanticsLabel('29.3.2026: No step data'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'overview cards use supplied readings and show an honest empty event',
      (tester) async {
    var opened = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: Column(children: [
      const HomeDailyBriefingCard(
          name: 'Alice',
          stepsProgress: .4,
          sleepLabel: '6 h 12 min',
          workoutsToday: 3),
      const HomeReadinessCard(
          stepsProgress: .4,
          sleepLabel: '6 h 12 min',
          pulse: 71,
          waterProgress: .2),
      HomeNextEventCard(event: null, onTap: () => opened++),
    ])))));
    expect(find.text('Sleep: 6 h 12 min'), findsOneWidget);
    expect(find.text('3 workouts logged today'), findsOneWidget);
    expect(find.text('71'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('No upcoming events today'), findsOneWidget);
    expect(find.text('Gym'), findsNothing);
    expect(find.text('Recovery'), findsNothing);
    await tester.tap(find.text('No upcoming events today'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home handles a long name and updates the chart after new data',
      (tester) async {
    final health = HealthProvider();
    final profile = ProfileProvider();
    await profile.setUser(userId: 'home');
    await profile.updatePersonalData(
        name: 'Aleksandra very long profile name that exceeds the header width',
        email: 'alice@example.com',
        age: 30,
        heightCm: 170,
        weightKg: 60);
    await _mount(tester, const HomeScreen(), health: health, profile: profile);
    health.updateSteps(1390);
    await _frames(tester);
    expect(
        tester
            .widget<StepsHistoryChart>(find.byType(StepsHistoryChart))
            .values
            .last,
        1390);
    expect(find.text('You slept 7 h 42 min'), findsNothing);
    expect(find.text('Gym'), findsNothing);
    await tester.ensureVisible(find.text('No upcoming events today'));
    await _frames(tester);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home quick action adds water and preserves calendar navigation',
      (tester) async {
    final health = HealthProvider();
    await _mount(tester, const HomeScreen(), health: health);
    await tester.ensureVisible(find.text('Add water'));
    await _frames(tester);
    await tester.tap(find.text('Add water'));
    await _frames(tester);
    await health.flush();
    expect(health.data.water, .25);
    await tester.ensureVisible(find.text('No upcoming events today'));
    await tester.tap(find.text('No upcoming events today'));
    await _frames(tester);
    expect(find.text('Calendar route'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home pulse card displays the reading without a detail link',
      (tester) async {
    await _mount(tester, const HomeScreen());
    await tester.ensureVisible(find.text('Pulse'));
    await _frames(tester);
    final pulseCard = find.ancestor(
      of: find.text('Pulse'),
      matching: find.byType(SoftCard),
    );
    expect(tester.widget<SoftCard>(pulseCard).onTap, isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final embedded in [false, true]) {
    final screens = <(String, Widget)>[
      ('steps', StepsDetailScreen(embedded: embedded)),
      ('calories', CaloriesDetailScreen(embedded: embedded)),
      ('temperature', TemperatureDetailScreen(embedded: embedded)),
      ('water', WaterDetailScreen(embedded: embedded)),
    ];
    for (final (name, screen) in screens) {
      testWidgets(
          '$name renders without overflow on a small screen, embedded=$embedded',
          (tester) async {
        await _mount(tester, screen);
        expect(find.byType(HealthBottomNav),
            embedded ? findsNothing : findsOneWidget);
        await tester.drag(
            find.byType(SingleChildScrollView).first, const Offset(0, -400));
        await _frames(tester);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets(
      'steps detail omits illustrative measurements and reports unavailable history',
      (tester) async {
    final health = HealthProvider();
    await _mount(tester, const StepsDetailScreen(), health: health);
    health.updateSteps(2345);
    health.updateCalories(321);
    await _frames(tester);
    expect(
        tester
            .widget<StepsHistoryChart>(find.byType(StepsHistoryChart))
            .values
            .last,
        2345);
    expect(find.text('10,842'), findsNothing);
    expect(find.text('6,680'), findsNothing);
    expect(find.text('1,975'), findsNothing);
    expect(find.text('No hourly step samples available.'), findsOneWidget);
    expect(find.text('321'), findsOneWidget);
    expect(find.text('kcal'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('water detail quick amounts still update the recorded timeline',
      (tester) async {
    final health = HealthProvider();
    await _mount(tester, const WaterDetailScreen(), health: health);
    await tester.ensureVisible(find.text('+250 ml'));
    await tester.tap(find.text('+250 ml'));
    await _frames(tester);
    await health.flush();
    expect(health.waterHistory.single.amountMl, 250);
    expect(find.text('0.25 L'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test(
      'rolling metric labels follow the actual weekdays across month boundaries',
      () {
    final dates = recentMetricDates(DateTime(2026, 11, 6));
    expect(dates.first, DateTime(2026, 10, 31));
    expect(dates.last, DateTime(2026, 11, 6));
    expect(metricWeekdayLabels(DateTime(2026, 11, 6)),
        ['S', 'S', 'M', 'T', 'W', 'T', 'F']);
  });
  for (final action in ['Add event', 'Log symptoms']) {
    testWidgets('home $action opens its actual form', (tester) async {
      await _mount(tester, const HomeScreen());
      await tester.ensureVisible(find.text(action));
      await _frames(tester);
      await tester.tap(find.text(action));
      await _frames(tester);
      expect(find.text(action == 'Add event' ? 'Add work event' : 'Cycle log'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
