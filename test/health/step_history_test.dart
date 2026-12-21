import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/models/health/local_health_state.dart';
import 'package:health_tracker_ui/models/health/metric_history.dart';
import 'package:health_tracker_ui/models/health/step_history.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/screens/metrics/detail_screens.dart';
import 'package:health_tracker_ui/screens/home/home_screens.dart';
import 'package:health_tracker_ui/services/health/step_history_reader.dart';
import 'package:health_tracker_ui/widgets/metrics/step_history_panel.dart';
import 'package:health_tracker_ui/widgets/metrics/steps_history_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _day(DateTime date) {
  final local = date.toLocal();
  return DateTime(local.year, local.month, local.day);
}

final _now = DateTime(2026, 11, 7, 15);
HealthDataPoint _point(DateTime at, num count, {String source = 'watch'}) =>
    HealthDataPoint(
        uuid: '$source-$at',
        value: NumericHealthValue(numericValue: count),
        type: HealthDataType.STEPS,
        unit: HealthDataUnit.COUNT,
        dateFrom: at,
        dateTo: at.add(const Duration(minutes: 1)),
        sourcePlatform: HealthPlatformType.appleHealth,
        sourceDeviceId: source,
        sourceId: source,
        sourceName: source);

class _Health extends Health {
  final samples = <HealthDataPoint>[];
  final totals = <DateTime, int?>{};
  final failures = <DateTime>{};
  final intervals = <(DateTime, DateTime)>[];
  bool failSamples = false, granted = true;
  Completer<void>? gate;
  @override
  Future<void> configure() async {}
  @override
  Future<bool> requestAuthorization(List<HealthDataType> types,
          {List<HealthDataAccess>? permissions}) async =>
      granted;
  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes(
      {required List<HealthDataType> types,
      required DateTime startTime,
      required DateTime endTime,
      Map<HealthDataType, HealthDataUnit>? preferredUnits,
      List<RecordingMethod> recordingMethodsToFilter = const []}) async {
    if (types.length == 1 && types.single == HealthDataType.STEPS) {
      if (gate != null) await gate!.future;
      if (failSamples) throw StateError('Read failed');
    }
    if (!types.contains(HealthDataType.STEPS)) return [];
    return samples
        .where((point) =>
            point.dateFrom.isBefore(endTime) && point.dateTo.isAfter(startTime))
        .toList();
  }

  @override
  Future<int?> getTotalStepsInInterval(DateTime startTime, DateTime endTime,
      {bool includeManualEntry = true}) async {
    intervals.add((startTime, endTime));
    if (failures.contains(_day(startTime))) throw StateError('Total failed');
    return totals[_day(startTime)];
  }

  void record(DateTime day, int total) {
    samples.add(_point(DateTime(day.year, day.month, day.day, 8), total));
    totals[_day(day)] = total;
  }
}

class _HangingTotalHealth extends _Health {
  final pending = Completer<int?>();
  @override
  Future<int?> getTotalStepsInInterval(DateTime startTime, DateTime endTime,
          {bool includeManualEntry = true}) =>
      pending.future;
}

Future<void> _onIOS(Future<void> Function() body) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
  try {
    await body();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('health_tracker/native'), (call) async => null);
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('native daily totals are used instead of summing overlapping sources',
      () async {
    final plugin = _Health();
    plugin.samples.addAll([
      _point(DateTime(2026, 11, 7, 8), 200),
      _point(DateTime(2026, 11, 7, 8), 300, source: 'phone')
    ]);
    plugin.totals[_day(_now)] = 350;
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.counts, [null, null, null, null, null, null, 350]);
    expect(result.hasErrors, isFalse);
    expect(plugin.intervals.single, (DateTime(2026, 11, 7), _now));
  });
  test('missing samples stay unknown while an observed zero stays zero',
      () async {
    final plugin = _Health()..record(_now, 0);
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.counts.last, 0);
    expect(result.counts.take(6).every((value) => value == null), isTrue);
    expect(plugin.intervals, hasLength(1));
  });
  test('empty Health data does not turn seven missing days into zeroes',
      () async {
    final plugin = _Health();
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.counts, List<int?>.filled(7, null));
    expect(result.hasErrors, isFalse);
    expect(plugin.intervals, isEmpty);
  });
  test('a sample-query error marks the whole window as failed', () async {
    final plugin = _Health()..failSamples = true;
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.failedDates, recentMetricDates(_now).toSet());
    expect(result.counts, List<int?>.filled(7, null));
    expect(plugin.intervals, isEmpty);
  });
  test('one failed native total does not erase the other days', () async {
    final plugin = _Health();
    for (final date in recentMetricDates(_now)) {
      plugin.record(date, date.day * 100);
    }
    final failed = DateTime(2026, 11, 4);
    plugin.failures.add(failed);
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.counts, [100, 200, 300, null, 500, 600, 700]);
    expect(result.failedDates, {failed});
  });
  for (final value in <int?>[null, -1, maxExactHealthInteger + 1]) {
    test('invalid native total $value is not presented as a measurement',
        () async {
      final plugin = _Health()..record(_now, 100);
      plugin.totals[_day(_now)] = value;
      final result =
          await AppleHealthStepHistoryReader(health: plugin).read(_now);
      expect(result.counts.last, isNull);
      expect(result.failedDates, {_day(_now)});
    });
  }
  test('malformed numeric samples cannot produce a recorded step count',
      () async {
    final plugin = _Health();
    plugin.samples.add(_point(DateTime(2026, 11, 7, 8), double.nan));
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.hasErrors, isTrue);
    expect(plugin.intervals, isEmpty);
  });
  test('a step-query timeout becomes a retryable read error', () async {
    final gate = Completer<void>();
    final plugin = _Health()..gate = gate;
    final result = await AppleHealthStepHistoryReader(
            health: plugin, queryTimeout: const Duration(milliseconds: 10))
        .read(_now);
    expect(result.failedDates, recentMetricDates(_now).toSet());
    gate.complete();
  });
  for (final now in [DateTime(2026, 3, 30, 15), DateTime(2026, 10, 26, 15)]) {
    test('daily intervals follow local calendar days across DST near $now',
        () async {
      final plugin = _Health();
      for (final date in recentMetricDates(now)) {
        plugin.record(date, 100);
      }
      final result =
          await AppleHealthStepHistoryReader(health: plugin).read(now);
      expect(result.counts, List.filled(7, 100));
      for (var i = 0; i < 6; i++) {
        expect(plugin.intervals[i].$1.hour, 0);
        expect(plugin.intervals[i].$2, plugin.intervals[i + 1].$1);
      }
      final transition = plugin.intervals
          .singleWhere((range) => range.$1.day == (now.month == 3 ? 29 : 25));
      expect(transition.$2.difference(transition.$1).inHours,
          now.month == 3 ? 23 : 25);
    });
  }
  test('UTC samples are assigned to their local calendar day', () async {
    final plugin = _Health();
    plugin.samples.add(_point(DateTime.utc(2026, 11, 6, 23, 30), 900));
    plugin.totals[DateTime(2026, 11, 7)] = 900;
    final result =
        await AppleHealthStepHistoryReader(health: plugin).read(_now);
    expect(result.counts.last, 900);
    expect(result.counts[5], isNull);
  });
  test('exact midnight never creates a zero-length native query', () async {
    final plugin = _Health()..record(DateTime(2026, 11, 6), 500);
    final result = await AppleHealthStepHistoryReader(health: plugin)
        .read(DateTime(2026, 11, 7));
    expect(result.counts[5], 500);
    expect(result.counts.last, isNull);
    expect(
        plugin.intervals.every((range) => range.$2.isAfter(range.$1)), isTrue);
  });
  test('history results defensively copy input collections', () {
    final counts = List<int?>.filled(7, null);
    final failures = {_day(_now)};
    final result = StepHistoryReadResult(
        asOf: _now, counts: counts, failedDates: failures);
    counts[0] = 500;
    failures.clear();
    expect(result.counts.first, isNull);
    expect(result.failedDates, {_day(_now)});
    expect(() => result.counts.clear(), throwsUnsupportedError);
    expect(() => result.failedDates.clear(), throwsUnsupportedError);
  });

  test('provider imports all days and today matches the native total',
      () async {
    final plugin = _Health();
    for (final date in recentMetricDates(_now)) {
      plugin.record(date, date.day * 100);
    }
    plugin.samples.add(_point(DateTime(2026, 11, 7, 8), 4000, source: 'phone'));
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.weeklySteps, [100, 200, 300, 400, 500, 600, 700]);
    expect(provider.data.steps, 700);
    expect(provider.bestRecordedStepDay, 700);
    expect(provider.averageRecordedSteps, 400);
    expect(provider.stepHistoryError, isNull);
  });
  test('historical steps alone establish a successful Health import', () async {
    final plugin = _Health()..record(DateTime(2026, 11, 5), 1200);
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.weeklySteps[4], 1200);
    expect(provider.weeklySteps.last, isNull);
  });
  test('averages include recorded zero and exclude missing days', () async {
    final plugin = _Health()
      ..record(DateTime(2026, 11, 5), 100)
      ..record(_now, 0);
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    expect(provider.averageRecordedSteps, 50);
    expect(provider.bestRecordedStepDay, 100);
  });
  test('failed refresh retains earlier confirmed dates and retry replaces them',
      () async {
    final plugin = _Health()
      ..record(DateTime(2026, 11, 6), 400)
      ..record(_now, 500);
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    plugin.failures.add(_day(_now));
    plugin.totals[_day(_now)] = 900;
    plugin.totals[DateTime(2026, 11, 6)] = 600;
    await provider.refreshAppleHealth();
    expect(provider.weeklySteps[5], 600);
    expect(provider.weeklySteps.last, 500);
    expect(provider.data.steps, 500);
    expect(provider.stepHistoryError, isNotNull);
    plugin.failures.clear();
    await provider.retryStepHistory();
    expect(provider.weeklySteps.last, 900);
    expect(provider.data.steps, 900);
    expect(provider.stepHistoryError, isNull);
  });
  test('read error preserves the previous complete history', () async {
    final plugin = _Health()..record(_now, 500);
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    final before = provider.weeklySteps;
    plugin.failSamples = true;
    await provider.refreshAppleHealth();
    expect(provider.weeklySteps, before);
    expect(provider.stepHistoryError, isNotNull);
  });
  test('new day shifts dated counts without assigning yesterday to today',
      () async {
    var now = _now;
    final plugin = _Health()..record(now, 500);
    final provider = HealthProvider(health: plugin, now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    now = DateTime(2026, 11, 8, 1);
    provider.refreshDay();
    expect(provider.weeklySteps[5], 500);
    expect(provider.weeklySteps.last, isNull);
    expect(provider.data.steps, 0);
    now = DateTime(2026, 11, 20);
    provider.refreshDay();
    expect(provider.weeklySteps, List<int?>.filled(7, null));
  });
  test('refresh finishing after midnight cannot publish its old totals',
      () async {
    var now = DateTime(2026, 11, 7, 23, 59);
    final plugin = _Health()..record(now, 500);
    final provider = HealthProvider(health: plugin, now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    final gate = Completer<void>();
    plugin.gate = gate;
    plugin.totals[_day(now)] = 999;
    final refresh = provider.refreshAppleHealth();
    await Future<void>.delayed(Duration.zero);
    now = DateTime(2026, 11, 8, 0, 1);
    gate.complete();
    await refresh;
    expect(provider.weeklySteps[5], 500);
    expect(provider.weeklySteps.last, isNull);
    expect(provider.lastSyncedAt, isNull);
  });
  test('disposed provider does not publish a late import', () async {
    final gate = Completer<void>();
    final plugin = _Health()
      ..record(_now, 500)
      ..gate = gate;
    final provider = HealthProvider(health: plugin, now: () => _now);
    await provider.ready;
    final request = provider.connectAppleHealth();
    await Future<void>.delayed(Duration.zero);
    provider.dispose();
    gate.complete();
    await request;
    expect(provider.weeklySteps, List<int?>.filled(7, null));
    expect(
        (await SharedPreferences.getInstance())
            .containsKey('guest_v1/apple_health_connected'),
        isFalse);
  });
  test('permission refusal does not query or invent step history', () async {
    final plugin = _Health()..granted = false;
    final provider = HealthProvider(health: plugin, now: () => _now);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(await provider.connectAppleHealth(), isFalse);
    expect(plugin.intervals, isEmpty);
    expect(provider.weeklySteps, List<int?>.filled(7, null));
  });
  test('explicit daily reset does not resurrect manual steps the next day',
      () async {
    var now = _now;
    final provider = HealthProvider(now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.updateSteps(500);
    expect(provider.weeklySteps.last, 500);
    provider.resetDailyData();
    now = DateTime(2026, 11, 8);
    provider.refreshDay();
    expect(provider.weeklySteps, List<int?>.filled(7, null));
  });

  testWidgets(
      'panel imports history and shows a recorded zero separately from a gap',
      (tester) => _onIOS(() async {
            final plugin = _Health()
              ..record(DateTime(2026, 11, 5), 1200)
              ..record(_now, 0);
            final provider = HealthProvider(health: plugin, now: () => _now);
            addTearDown(provider.dispose);
            await provider.ready;
            await tester.pumpWidget(ChangeNotifierProvider.value(
                value: provider,
                child: const MaterialApp(
                    home: Scaffold(
                        body: SingleChildScrollView(
                            child: StepHistoryPanel())))));
            await tester.tap(find.text('Import from Apple Health'));
            await tester.pumpAndSettle();
            final chart = tester
                .widget<StepsHistoryChart>(find.byType(StepsHistoryChart));
            expect(chart.values[4], 1200);
            expect(chart.values.last, 0);
            expect(chart.values[5], isNull);
            expect(find.text('2 of 7 days with step data'), findsOneWidget);
            expect(find.text('Refresh step history'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }));
  testWidgets(
      'panel displays a read failure and retry imports the missing day',
      (tester) => _onIOS(() async {
            final plugin = _Health()..record(_now, 500);
            plugin.failures.add(_day(_now));
            final provider = HealthProvider(health: plugin, now: () => _now);
            addTearDown(provider.dispose);
            await provider.ready;
            await provider.connectAppleHealth();
            await tester.pumpWidget(ChangeNotifierProvider.value(
                value: provider,
                child: const MaterialApp(
                    home: Scaffold(
                        body: SingleChildScrollView(
                            child: StepHistoryPanel())))));
            await tester.pumpAndSettle();
            expect(find.text('Try again'), findsOneWidget);
            plugin.failures.clear();
            await tester.tap(find.text('Try again'));
            await tester.pumpAndSettle();
            expect(
                tester
                    .widget<StepsHistoryChart>(find.byType(StepsHistoryChart))
                    .values
                    .last,
                500);
            expect(find.text('Try again'), findsNothing);
            expect(tester.takeException(), isNull);
          }));
  testWidgets(
      'panel exposes loading and prevents a duplicate import',
      (tester) => _onIOS(() async {
            final gate = Completer<void>();
            final plugin = _Health()
              ..record(_now, 500)
              ..gate = gate;
            final provider = HealthProvider(health: plugin, now: () => _now);
            addTearDown(provider.dispose);
            await provider.ready;
            await tester.pumpWidget(ChangeNotifierProvider.value(
                value: provider,
                child: const MaterialApp(
                    home: Scaffold(
                        body: SingleChildScrollView(
                            child: StepHistoryPanel())))));
            await tester.tap(find.text('Import from Apple Health'));
            await tester.pump();
            expect(provider.isSyncing, isTrue);
            expect(find.byType(LinearProgressIndicator), findsOneWidget);
            final button = tester.widget<TextButton>(
                find.widgetWithText(TextButton, 'Import from Apple Health'));
            expect(button.onPressed, isNull);
            gate.complete();
            await tester.pumpAndSettle();
            expect(provider.isSyncing, isFalse);
            expect(plugin.intervals, hasLength(1));
            expect(tester.takeException(), isNull);
          }));
  test('a failed historical refresh remains visible after midnight', () async {
    var now = _now;
    final plugin = _Health()..record(now, 500);
    final provider = HealthProvider(health: plugin, now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    await provider.connectAppleHealth();
    plugin.failSamples = true;
    await provider.refreshAppleHealth();
    now = DateTime(2026, 11, 8, 1);
    provider.refreshDay();
    expect(provider.weeklySteps[5], 500);
    expect(provider.stepHistoryError, isNotNull);
  });
  test('a native-total timeout is isolated to its observed day', () async {
    final plugin = _HangingTotalHealth()..record(_now, 100);
    final result = await AppleHealthStepHistoryReader(
            health: plugin, queryTimeout: const Duration(milliseconds: 10))
        .read(_now);
    expect(result.failedDates, {_day(_now)});
    expect(result.counts.last, isNull);
    plugin.pending.complete(100);
  });
  for (final home in [true, false]) {
    testWidgets(
        '${home ? 'home' : 'steps'} screen shows all imported daily totals',
        (tester) => _onIOS(() async {
              final plugin = _Health();
              for (final date in recentMetricDates(_now)) {
                plugin.record(date, date.day * 100);
              }
              final health = HealthProvider(health: plugin, now: () => _now);
              final calendar = CalendarDataProvider();
              final profile = ProfileProvider();
              addTearDown(health.dispose);
              addTearDown(calendar.dispose);
              addTearDown(profile.dispose);
              await Future.wait([health.ready, calendar.ready, profile.ready]);
              await health.connectAppleHealth();
              await tester.binding.setSurfaceSize(const Size(360, 640));
              addTearDown(() => tester.binding.setSurfaceSize(null));
              await tester.pumpWidget(MultiProvider(
                  providers: [
                    ChangeNotifierProvider.value(value: health),
                    ChangeNotifierProvider.value(value: calendar),
                    ChangeNotifierProvider.value(value: profile),
                  ],
                  child: MaterialApp(
                      home: home
                          ? const HomeScreen()
                          : const StepsDetailScreen())));
              await tester.pump();
              await tester.pump(const Duration(seconds: 2));
              await tester.pump(const Duration(seconds: 2));
              expect(
                  tester
                      .widget<StepsHistoryChart>(find.byType(StepsHistoryChart))
                      .values,
                  [100, 200, 300, 400, 500, 600, 700]);
              expect(tester.takeException(), isNull);
              await tester.pumpWidget(const SizedBox.shrink());
            }));
  }
}
