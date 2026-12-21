import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/models/health/local_health_state.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/local_health_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('round trip preserves settings, whole millilitres and timestamps',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final repository = LocalHealthRepository(store: store);
    final timestamp = DateTime(2026, 10, 31, 12, 30);
    await repository.save(LocalHealthState(
        stepsGoal: 8000,
        caloriesGoal: 600,
        waterGoal: 2.5,
        remindersEnabled: false,
        reminderMinutes: 90,
        manualEntriesEnabled: false,
        waterEntries: [
          WaterIntakeEntry(amountMl: 250, recordedAt: timestamp)
        ]));
    final state = (await LocalHealthRepository(store: store).load()).state;
    expect(state.stepsGoal, 8000);
    expect(state.caloriesGoal, 600);
    expect(state.waterGoal, 2.5);
    expect(state.remindersEnabled, isFalse);
    expect(state.reminderMinutes, 90);
    expect(state.manualEntriesEnabled, isFalse);
    expect(state.waterEntries.single.amountMl, 250);
    expect(state.waterEntries.single.recordedAt, timestamp);
  });
  test('entries are immutable and are grouped by local calendar day', () {
    final entries = [
      WaterIntakeEntry(
          amountMl: 250, recordedAt: DateTime(2026, 10, 31, 23, 59)),
      WaterIntakeEntry(amountMl: 500, recordedAt: DateTime(2026, 11, 1, 0, 1))
    ];
    final state = LocalHealthState(waterEntries: entries);
    entries.clear();
    expect(state.waterEntries, hasLength(2));
    expect(state.waterMlFor(DateTime(2026, 10, 31)), 250);
    expect(state.waterMlFor(DateTime(2026, 11, 1)), 500);
    expect(() => state.waterEntries.clear(), throwsUnsupportedError);
  });
  test('different accounts have different health snapshots', () async {
    await LocalHealthRepository(store: AccountLocalStore(userId: 'alice'))
        .save(LocalHealthState(waterGoal: 3));
    final other =
        await LocalHealthRepository(store: AccountLocalStore(userId: 'bob'))
            .load();
    expect(other.state.waterGoal, 2);
  });
  for (final raw in [
    'null',
    '{broken',
    '[]',
    jsonEncode({...LocalHealthState().toJson(), 'stepsGoal': 0}),
    jsonEncode({...LocalHealthState().toJson(), 'waterGoal': 'bad'}),
    jsonEncode({...LocalHealthState().toJson(), 'reminderMinutes': 1.5}),
    jsonEncode({...LocalHealthState().toJson(), 'version': 99})
  ]) {
    test('malformed snapshot is rejected atomically: $raw', () async {
      final store = AccountLocalStore(userId: 'alice');
      await store.writeString(LocalHealthRepository.storageKey, raw);
      final repository = LocalHealthRepository(store: store);
      final loaded = await repository.load();
      expect(loaded.hadInvalidData, isTrue);
      expect(loaded.state.stepsGoal, 10000);
      expect(await store.readString(LocalHealthRepository.storageKey), raw);
      await repository.save(LocalHealthState(waterGoal: 3));
      final prefs = await SharedPreferences.getInstance();
      final recovery = prefs.getKeys().where((key) => key.startsWith(
          store.key('${LocalHealthRepository.storageKey}_recovery_')));
      expect(recovery, hasLength(1));
      expect(prefs.getString(recovery.single), raw);
      expect((await repository.load()).state.waterGoal, 3);
    });
  }
  test('invalid entries cannot partially restore goals', () {
    final json = {
      ...LocalHealthState(stepsGoal: 9000).toJson(),
      'waterEntries': [
        {'amountMl': -1, 'recordedAt': '2026-10-31T12:00:00.000Z'}
      ]
    };
    expect(() => LocalHealthState.fromJson(json), throwsFormatException);
  });
}
