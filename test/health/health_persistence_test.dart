import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/models/health/local_health_state.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/local_health_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControlledStore extends AccountLocalStore {
  _ControlledStore({super.userId});
  bool failRead = false;
  bool failWrite = false;
  Completer<void>? readGate;
  @override
  Future<String?> readString(String name) async {
    if (name == LocalHealthRepository.storageKey) {
      if (failRead) throw StateError('Read failed');
      final gate = readGate;
      if (gate != null) await gate.future;
    }
    return super.readString(name);
  }

  @override
  Future<void> writeString(String name, String value) => failWrite
      ? Future<void>.error(StateError('Write failed'))
      : super.writeString(name, value);
  @override
  Future<void> writeStrings(Map<String, String> values) => failWrite
      ? Future<void>.error(StateError('Write failed'))
      : super.writeStrings(values);
}

class _ImportedHealth extends Health {
  _ImportedHealth(this.timestamp);
  final DateTime timestamp;
  @override
  Future<int?> getTotalStepsInInterval(DateTime startTime, DateTime endTime,
          {bool includeManualEntry = true}) async =>
      500;
  Completer<void>? gate;
  @override
  Future<void> configure() async {}
  @override
  Future<bool> requestAuthorization(List<HealthDataType> types,
          {List<HealthDataAccess>? permissions}) async =>
      true;
  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes({
    required List<HealthDataType> types,
    required DateTime startTime,
    required DateTime endTime,
    Map<HealthDataType, HealthDataUnit>? preferredUnits,
    List<RecordingMethod> recordingMethodsToFilter = const [],
  }) async {
    if (gate != null) await gate!.future;
    return [
      for (final type in types)
        if (type == HealthDataType.STEPS)
          HealthDataPoint(
              uuid: 'steps',
              value: NumericHealthValue(numericValue: 500),
              type: type,
              unit: HealthDataUnit.COUNT,
              dateFrom: timestamp.subtract(const Duration(minutes: 1)),
              dateTo: timestamp,
              sourcePlatform: HealthPlatformType.appleHealth,
              sourceDeviceId: 'test',
              sourceId: 'test',
              sourceName: 'test'),
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final day = DateTime(2026, 10, 31, 12);

  test('restart restores water, goals and preferences in the same account',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final first = HealthProvider(store: store, now: () => day);
    await first.ready;
    first.addWater(.25);
    first.addWater(.5);
    first.updateStepsGoal(8000);
    first.updateCaloriesGoal(600);
    first.updateWaterGoal(2.5);
    first.setHydrationRemindersEnabled(false);
    first.setHydrationReminderMinutes(90);
    first.setManualEntriesEnabled(false);
    await first.flush();
    first.dispose();
    final restored = HealthProvider(store: store, now: () => day);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.data.water, .75);
    expect(restored.waterHistory, hasLength(2));
    expect(restored.data.stepsGoal, 8000);
    expect(restored.data.caloriesGoal, 600);
    expect(restored.data.waterGoal, 2.5);
    expect(restored.hydrationRemindersEnabled, isFalse);
    expect(restored.hydrationReminderMinutes, 90);
    expect(restored.manualEntriesEnabled, isFalse);
    expect(restored.hasUnsavedChanges, isFalse);
    expect(restored.storageError, isNull);
  });

  test('editing during initialization replays over saved values', () async {
    final store = _ControlledStore(userId: 'alice');
    await LocalHealthRepository(store: store).save(LocalHealthState(
        stepsGoal: 9000,
        waterGoal: 3,
        waterEntries: [WaterIntakeEntry(amountMl: 500, recordedAt: day)]));
    store.readGate = Completer<void>();
    final provider = HealthProvider(store: store, now: () => day);
    addTearDown(provider.dispose);
    provider.addWater(.25);
    provider.updateCaloriesGoal(700);
    expect(provider.data.water, .25);
    store.readGate!.complete();
    await provider.ready;
    await provider.flush();
    expect(provider.data.water, .75);
    expect(provider.data.stepsGoal, 9000);
    expect(provider.data.waterGoal, 3);
    expect(provider.data.caloriesGoal, 700);
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(day),
        750);
  });

  test(
      'initialization crossing midnight preserves edits on their original dates',
      () async {
    var now = DateTime(2026, 10, 31, 23, 59);
    final store = _ControlledStore(userId: 'alice');
    await LocalHealthRepository(store: store).save(LocalHealthState(
        waterEntries: [WaterIntakeEntry(amountMl: 500, recordedAt: now)]));
    store.readGate = Completer<void>();
    final provider = HealthProvider(store: store, now: () => now);
    addTearDown(provider.dispose);
    provider.addWater(.25);
    now = DateTime(2026, 11, 1, 0, 1);
    provider.addWater(.5);
    store.readGate!.complete();
    await provider.ready;
    await provider.flush();
    expect(provider.data.water, .5);
    expect(provider.waterHistory, hasLength(1));
    expect(provider.allWaterHistory, hasLength(3));
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(DateTime(2026, 10, 31)),
        750);
  });

  test('new day clears daily values and retains goals and previous history',
      () async {
    var now = DateTime(2026, 10, 31, 23, 59);
    final store = AccountLocalStore(userId: 'alice');
    final provider = HealthProvider(store: store, now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.5);
    provider.updateWaterGoal(3);
    provider.updateStepsGoal(7000);
    provider.setHydrationReminderMinutes(60);
    provider.updateSteps(2000);
    provider.updateCalories(100);
    await provider.flush();
    now = DateTime(2026, 11, 1, 0, 1);
    provider.refreshDay();
    expect(provider.data.water, 0);
    expect(provider.data.steps, 0);
    expect(provider.data.calories, 0);
    expect(provider.waterHistory, isEmpty);
    expect(provider.allWaterHistory, hasLength(1));
    expect(provider.data.waterGoal, 3);
    expect(provider.data.stepsGoal, 7000);
    expect(provider.hydrationReminderMinutes, 60);
    provider.addWater(.25);
    await provider.flush();
    final restored = HealthProvider(store: store, now: () => now);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.data.water, .25);
    expect(restored.allWaterHistory, hasLength(2));
  });

  test('reading data after a date change also refreshes the daily state',
      () async {
    var now = day;
    final provider = HealthProvider(now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.5);
    await provider.flush();
    now = DateTime(2026, 11, 1, 12);
    expect(provider.data.water, 0);
    expect(provider.waterProgress, 0);
    expect(provider.waterHistory, isEmpty);
    expect(provider.allWaterHistory, hasLength(1));
  });

  test('reset only removes current day water and retains permanent settings',
      () async {
    var now = day;
    final provider = HealthProvider(now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.5);
    now = DateTime(2026, 11, 1, 12);
    provider.addWater(.25);
    provider.updateWaterGoal(3);
    provider.resetDailyData();
    await provider.flush();
    expect(provider.data.water, 0);
    expect(provider.waterHistory, isEmpty);
    expect(provider.allWaterHistory, hasLength(1));
    expect(provider.data.waterGoal, 3);
  });

  test('absolute water update keeps total and timeline consistent', () async {
    final provider = HealthProvider(now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.5);
    provider.updateWater(.3);
    await provider.flush();
    expect(provider.data.water, .3);
    expect(provider.waterHistory.single.amountMl, 300);
    provider.updateWater(0);
    await provider.flush();
    expect(provider.waterHistory, isEmpty);
    expect(provider.data.water, 0);
  });

  test('rapid updates preserve the latest snapshot without decimal drift',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final provider = HealthProvider(store: store, now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    for (var i = 0; i < 50; i++) {
      provider.addWater(.1);
    }
    await provider.flush();
    expect(provider.data.water, 5);
    expect(provider.waterHistory, hasLength(50));
    final restored = HealthProvider(store: store, now: () => day);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.data.water, 5);
    expect(restored.waterHistory, hasLength(50));
  });

  test('invalid amounts and goals cannot corrupt persistent values', () async {
    final provider = HealthProvider(now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    for (final value in [
      double.nan,
      double.infinity,
      double.maxFinite,
      -1.0,
      0.0,
      .00001
    ]) {
      provider.addWater(value);
    }
    provider.updateStepsGoal(0);
    provider.updateCaloriesGoal(-1);
    provider.updateWaterGoal(double.infinity);
    provider.setHydrationReminderMinutes(0);
    await provider.flush();
    expect(provider.data.water, 0);
    expect(provider.waterHistory, isEmpty);
    expect(provider.data.stepsGoal, 10000);
    expect(provider.data.caloriesGoal, 500);
    expect(provider.data.waterGoal, 2);
    expect(provider.hydrationReminderMinutes, 120);
  });

  test('water and preferences do not leak to another account or guest',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final provider = HealthProvider(store: store, now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.5);
    provider.updateWaterGoal(3);
    await provider.flush();
    for (final otherStore in [
      AccountLocalStore(userId: 'bob'),
      AccountLocalStore.guest()
    ]) {
      final other = HealthProvider(store: otherStore, now: () => day);
      await other.ready;
      expect(other.data.water, 0);
      expect(other.data.waterGoal, 2);
      expect(other.allWaterHistory, isEmpty);
      other.dispose();
    }
  });

  test('failed writes keep edits in memory and retry saves them', () async {
    final store = _ControlledStore(userId: 'alice');
    final provider = HealthProvider(store: store, now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.25);
    await provider.flush();
    store.failWrite = true;
    provider.addWater(.5);
    await expectLater(provider.flush(), throwsStateError);
    expect(provider.data.water, .75);
    expect(provider.storageError, isNotNull);
    expect(provider.hasUnsavedChanges, isTrue);
    store.failWrite = false;
    await provider.retryLocalSave();
    expect(provider.storageError, isNull);
    expect(provider.hasUnsavedChanges, isFalse);
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(day),
        750);
  });

  test('failed read cannot overwrite saved water with initial defaults',
      () async {
    final store = _ControlledStore(userId: 'alice');
    await LocalHealthRepository(store: store).save(LocalHealthState(
        stepsGoal: 9000,
        waterEntries: [WaterIntakeEntry(amountMl: 500, recordedAt: day)]));
    store.failRead = true;
    final provider = HealthProvider(store: store, now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(provider.isLoadingLocal, isFalse);
    expect(provider.storageError, isNotNull);
    provider.addWater(.25);
    provider.updateWaterGoal(3);
    await expectLater(provider.flush(), throwsStateError);
    store.failRead = false;
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(day),
        500);
    await provider.retryLocalSave();
    expect(provider.data.water, .75);
    expect(provider.data.stepsGoal, 9000);
    expect(provider.data.waterGoal, 3);
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(day),
        750);
  });

  test('pending accepted edits are saved even if the session is disposed',
      () async {
    final store = _ControlledStore(userId: 'alice')
      ..readGate = Completer<void>();
    final provider = HealthProvider(store: store, now: () => day);
    provider.addWater(.25);
    provider.dispose();
    store.readGate!.complete();
    await provider.ready;
    await provider.flush();
    expect(
        (await LocalHealthRepository(store: store).load())
            .state
            .waterMlFor(day),
        250);
  });

  test(
      'deleting an account prevents pending initialization from restoring its water',
      () async {
    final store = _ControlledStore(userId: 'deleted-health')
      ..readGate = Completer<void>();
    final provider = HealthProvider(store: store, now: () => day);
    provider.addWater(.25);
    await store.clearAccount();
    provider.dispose();
    store.readGate!.complete();
    await provider.ready;
    await provider.flush();
    expect(
        (await LocalHealthRepository(
                    store: AccountLocalStore(userId: 'deleted-health'))
                .load())
            .state
            .waterEntries,
        isEmpty);
  });

  test('next midnight follows daylight saving calendar boundaries', () async {
    var now = DateTime(2026, 3, 29, 0);
    final provider = HealthProvider(now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    expect(provider.timeUntilNextDay, DateTime(2026, 3, 30).difference(now));
    now = DateTime(2026, 10, 25);
    expect(provider.timeUntilNextDay, DateTime(2026, 10, 26).difference(now));
    // Under TZ=Europe/Warsaw these days are 23 and 25 hours long.
    if (DateTime(2026, 3, 29).timeZoneName == 'CET') {
      now = DateTime(2026, 3, 29);
      expect(provider.timeUntilNextDay, const Duration(hours: 23));
      now = DateTime(2026, 10, 25);
      expect(provider.timeUntilNextDay, const Duration(hours: 25));
    }
  });
  test('Apple Health refresh preserves app-owned water and goals', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final provider =
        HealthProvider(health: _ImportedHealth(day), now: () => day);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.75);
    provider.updateDailyGoals(steps: 7000, calories: 600, waterLitres: 3);
    await provider.flush();
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.data.steps, 500);
    expect(provider.data.water, .75);
    expect(provider.data.stepsGoal, 7000);
    expect(provider.data.waterGoal, 3);
  });
  test(
      'an import finishing after midnight cannot republish yesterday’s metrics',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    var now = DateTime(2026, 10, 31, 23, 59);
    final plugin = _ImportedHealth(now)..gate = Completer<void>();
    final provider = HealthProvider(health: plugin, now: () => now);
    addTearDown(provider.dispose);
    await provider.ready;
    provider.addWater(.25);
    await provider.flush();
    final request = provider.connectAppleHealth();
    await Future<void>.delayed(Duration.zero);
    now = DateTime(2026, 11, 1, 0, 1);
    plugin.gate!.complete();
    await request;
    expect(provider.data.steps, 0);
    expect(provider.data.water, 0);
    expect(provider.allWaterHistory, hasLength(1));
    expect(provider.lastSyncedAt, isNull);
  });
  test('invalid batch of daily targets leaves all previous targets intact',
      () async {
    final provider = HealthProvider();
    addTearDown(provider.dispose);
    await provider.ready;
    provider.updateDailyGoals(steps: 7000, calories: 0, waterLitres: 3);
    await provider.flush();
    expect(provider.data.stepsGoal, 10000);
    expect(provider.data.caloriesGoal, 500);
    expect(provider.data.waterGoal, 2);
  });
  test('reopening immediately after rapid edits restores the final snapshot',
      () async {
    final store = AccountLocalStore(userId: 'fast-reopen');
    final first = HealthProvider(store: store, now: () => day);
    await first.ready;
    for (var i = 0; i < 20; i++) {
      first.addWater(.1);
    }
    first.dispose();
    final restored = HealthProvider(
        store: AccountLocalStore(userId: 'fast-reopen'), now: () => day);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.data.water, 2);
    expect(restored.waterHistory, hasLength(20));
  });
}
