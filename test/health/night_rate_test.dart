import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/services/health/health_sync_service.dart';
import 'package:health_tracker_ui/widgets/sleep/night_rate_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime(2026, 12, 25, 23);
  final end = DateTime(2026, 12, 26, 7);
  test('sleep rates exclude daytime and awake readings across midnight',
      () async {
    SharedPreferences.setMockInitialValues({});
    Map<String, Object> sample(String type, num value, int hour,
            [int? until]) =>
        {
          'type': type,
          'value': value,
          'source': 'Watch',
          'id': '$type-$hour',
          'start': start.add(Duration(hours: hour)).millisecondsSinceEpoch,
          'end':
              start.add(Duration(hours: until ?? hour)).millisecondsSinceEpoch,
        };
    final health = HealthProvider(
        now: () => DateTime(2026, 12, 26, 12),
        samplePoints: healthSyncPoints([
          sample('sleep_analysis', 3, 0, 3),
          sample('sleep_analysis', 2, 3, 4),
          sample('sleep_analysis', 4, 4, 8),
          sample('heart_rate', 55, 0),
          sample('heart_rate', 105, 3),
          sample('heart_rate', 95, 8),
          sample('respiratory_rate', 14.5, 5),
          sample('respiratory_rate', 20, -1),
        ]));
    addTearDown(health.dispose);
    await health.ready;
    expect(health.nightRates(breathing: false).single.value, 55);
    expect(health.nightRates(breathing: true).single.value, 14.5);
  });
  test(
      'daily averages do not become midnight readings, timed intervals use their centre',
      () async {
    SharedPreferences.setMockInitialValues({});
    for (final aggregate in [true, false]) {
      final health = HealthProvider(
          now: () => DateTime(2026, 12, 26, 12),
          samplePoints: healthSyncPoints([
            {
              'type': 'sleep_analysis',
              'value': 3,
              'source': 'Watch',
              'id': 'sleep',
              'start': start.millisecondsSinceEpoch,
              'end': end.millisecondsSinceEpoch
            },
            {
              'type': 'respiratory_rate',
              'value': 16.5,
              'source': 'Watch',
              'id': aggregate
                  ? 'healthkit:aggregate:respiratory_rate:2026-12-26'
                  : 'healthkit:sample',
              'start': (aggregate
                      ? DateTime(2026, 12, 26)
                      : start.subtract(const Duration(minutes: 1)))
                  .millisecondsSinceEpoch,
              'end': (aggregate
                      ? DateTime(2026, 12, 27)
                      : start.add(const Duration(minutes: 3)))
                  .millisecondsSinceEpoch
            },
          ]));
      addTearDown(health.dispose);
      await health.ready;
      final rates = health.nightRates(breathing: true);
      if (aggregate) {
        expect(rates, isEmpty);
        expect(health.breathingHint, contains('16.5 breaths/min'));
      } else {
        expect(rates.single.time, start.add(const Duration(minutes: 1)));
      }
    }
  });
  testWidgets('narrow cards handle empty, constant and variable rates',
      (tester) async {
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      for (final list in <List<RateSample>>[
        [],
        [(time: start, value: 14.5)],
        [
          (time: start, value: 14.5),
          (time: start.add(const Duration(hours: 2)), value: 23)
        ]
      ]) {
        await tester.pumpWidget(MaterialApp(
            theme: theme,
            home: Scaffold(
                body: SizedBox(
                    width: 280,
                    child: NightRateCard(
                        start: start,
                        end: end,
                        breathing: true,
                        samples: list)))));
        await tester.pumpAndSettle();
        expect(find.textContaining(list.isEmpty ? 'No overnight' : '14.5'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
