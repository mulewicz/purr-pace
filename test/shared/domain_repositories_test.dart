import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/models/calendar/calendar_snapshot.dart';
import 'package:health_tracker_ui/models/focus/focus_snapshot.dart';
import 'package:health_tracker_ui/models/focus/focus_flora_models.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/calendar_repository.dart';
import 'package:health_tracker_ui/repositories/focus_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControlledStore extends AccountLocalStore {
  _ControlledStore() : super(userId: 'domain-tests');
  bool failRead = false, failWrite = false;
  Completer<void>? writeGate;
  @override
  Future<String?> readString(String name) => failRead
      ? Future<String?>.error(StateError('Read failed'))
      : super.readString(name);
  @override
  Future<void> writeStrings(Map<String, String> values) async {
    if (failWrite) throw StateError('Write failed');
    if (writeGate != null) await writeGate!.future;
    await super.writeStrings(values);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final day = DateTime(2026, 11, 2);
  WorkCalendarEvent event(String id) => WorkCalendarEvent(
      id: id,
      title: 'Review $id',
      date: day,
      startMinute: 540,
      endMinute: 600,
      reminderMinutes: 15,
      location: 'Studio',
      category: 'Work');
  WorkoutCalendarEvent workout(String id) => WorkoutCalendarEvent(
      id: id,
      date: day,
      type: 'Running',
      durationMinutes: 30,
      distanceKm: 4.5,
      calories: 250,
      intensity: 'Moderate',
      notes: 'Note');
  PeriodLog log() => PeriodLog(
      date: day,
      symptoms: ['Headache'],
      mood: 'Calm',
      cramps: 2,
      flow: 'Light',
      energy: 3,
      notes: 'Note');

  test('calendar snapshot round trip preserves every record type', () async {
    final store = AccountLocalStore(userId: 'alice');
    final repo = CalendarRepository(store: store);
    await repo.save(CalendarSnapshot(
        cycleStart: day,
        cycleLength: 30,
        periodLength: 6,
        workEvents: [event('a')],
        workouts: [workout('w')],
        periodLogs: [log()]));
    final restored = (await repo.load())!;
    expect(restored.cycleLength, 30);
    expect(restored.periodLength, 6);
    expect(restored.workEvents.single.title, 'Review a');
    expect(restored.workouts.single.distanceKm, 4.5);
    expect(restored.periodLogs.single.symptoms, ['Headache']);
  });
  test('snapshot lists and symptom inputs cannot be mutated externally', () {
    final source = [event('a')];
    final symptoms = ['Headache'];
    final period = PeriodLog(
        date: day,
        symptoms: symptoms,
        mood: '',
        cramps: 0,
        flow: '',
        energy: 0,
        notes: '');
    final snapshot = CalendarSnapshot(
        cycleStart: day, workEvents: source, periodLogs: [period]);
    source.clear();
    symptoms.clear();
    expect(snapshot.workEvents, hasLength(1));
    expect(period.symptoms, ['Headache']);
    expect(() => snapshot.workEvents.clear(), throwsUnsupportedError);
    expect(() => period.symptoms.clear(), throwsUnsupportedError);
  });
  test('reading sample migration does not rewrite original data', () async {
    final store = AccountLocalStore(userId: 'alice');
    final raw = jsonEncode(CalendarSnapshot(
            cycleStart: day,
            workEvents: [event('sample-old'), event('real')],
            workouts: [workout('sample-workout'), workout('real-workout')])
        .toJson());
    await store.writeString(CalendarRepository.storageKey, raw);
    final restored = (await CalendarRepository(store: store).load())!;
    expect(restored.workEvents.single.id, 'real');
    expect(restored.workouts.single.id, 'real-workout');
    expect(await store.readString(CalendarRepository.storageKey), raw);
  });
  test('concurrent calendar changes compose without losing records', () async {
    final store = AccountLocalStore(userId: 'alice');
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await Future.wait([
      data.addWorkEvent(event('a')),
      data.addWorkEvent(event('b')),
      data.addWorkout(workout('w')),
      data.savePeriodLog(log())
    ]);
    expect(data.workEventsFor(day), hasLength(2));
    expect(data.workoutsFor(day), hasLength(1));
    expect(data.periodLogFor(day), isNotNull);
    final saved = (await CalendarRepository(store: store).load())!;
    expect(saved.workEvents, hasLength(2));
    expect(saved.workouts, hasLength(1));
    expect(saved.periodLogs, hasLength(1));
  });
  test('failed calendar save does not publish or duplicate an event on retry',
      () async {
    final store = _ControlledStore();
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await data.ready;
    store.failWrite = true;
    await expectLater(data.addWorkEvent(event('a')), throwsStateError);
    expect(data.workEventsFor(day), isEmpty);
    expect(data.storageError, isNotNull);
    store.failWrite = false;
    await data.addWorkEvent(event('a'));
    expect(data.workEventsFor(day), hasLength(1));
    expect(data.storageError, isNull);
  });
  test('read failure blocks calendar writes until a successful reload',
      () async {
    final store = _ControlledStore();
    await CalendarRepository(store: store)
        .save(CalendarSnapshot(cycleStart: day, workEvents: [event('saved')]));
    store.failRead = true;
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await data.ready;
    await expectLater(data.addWorkEvent(event('new')), throwsStateError);
    expect(data.workEventsFor(day), isEmpty);
    store.failRead = false;
    await data.retryLoad();
    await data.addWorkEvent(event('new'));
    expect(data.workEventsFor(day), hasLength(2));
    expect(data.loadError, isNull);
    await data.retryLoad();
    expect(data.workEventsFor(day), hasLength(2));
  });
  test('calendar only publishes a record when its write completes', () async {
    final store = _ControlledStore()..writeGate = Completer<void>();
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await data.ready;
    final write = data.addWorkEvent(event('a'));
    await Future<void>.delayed(Duration.zero);
    expect(data.workEventsFor(day), isEmpty);
    store.writeGate!.complete();
    await write;
    expect(data.workEventsFor(day), hasLength(1));
  });
  test('calendar deletion removes only the requested event and workout',
      () async {
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.addWorkEvent(event('a'));
    await data.addWorkEvent(event('b'));
    await data.addWorkout(workout('w'));
    await data.deleteWorkEvent('a');
    await data.deleteWorkout('w');
    expect(data.workEventsFor(day).single.id, 'b');
    expect(data.workoutsFor(day), isEmpty);
  });
  test('unknown calendar update does not create an empty saved record',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final data = CalendarDataProvider(store: store);
    addTearDown(data.dispose);
    await data.updateWorkEvent(event('missing'));
    expect(await store.readString(CalendarRepository.storageKey), isNull);
  });
  test(
      'malformed calendar cannot partially restore and its original is archived',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final raw = jsonEncode(
        {...CalendarSnapshot(cycleStart: day).toJson(), 'cycleLength': 0});
    await store.writeString(CalendarRepository.storageKey, raw);
    final repo = CalendarRepository(store: store);
    await expectLater(repo.load(), throwsFormatException);
    expect(await store.readString(CalendarRepository.storageKey), raw);
    await repo.save(CalendarSnapshot(cycleStart: day));
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getKeys().any((key) => key.startsWith(
            store.key('${CalendarRepository.storageKey}_recovery_'))),
        isTrue);
  });
  test('focus legacy v2 layout round trips maps, plants and sessions',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final repo = FocusRepository(store: store);
    final session = FocusSession(
        id: 's',
        startedAt: day,
        durationMinutes: 25,
        completed: true,
        plantId: 'japan-cherry-blossom',
        countryId: 'japan',
        focusAreaId: 'study');
    await repo.save(FocusSnapshot(
        selectedArea: 'study',
        weeklySummaryArea: 'study',
        totalMinutes: 25,
        sessionsCompleted: 1,
        minutesByArea: {'study': 25},
        sessionsByArea: {'study': 1},
        plantMinutes: {'japan-cherry-blossom': 25},
        sessions: [session]));
    final saved = (await repo.load())!;
    expect(saved.selectedArea, 'study');
    expect(saved.minutesByArea['study'], 25);
    expect(saved.plantMinutes['japan-cherry-blossom'], 25);
    expect(saved.sessions.single.startedAt.isAtSameMomentAs(day), isTrue);
    final raw =
        jsonDecode((await store.readString(FocusRepository.storageKey))!)
            as Map<String, dynamic>;
    expect(raw['minutesByArea'], isA<String>());
  });
  test('focus snapshots copy caller maps and lists', () {
    final minutes = {'study': 25};
    final sessions = <FocusSession>[];
    final snapshot = FocusSnapshot(minutesByArea: minutes, sessions: sessions);
    minutes.clear();
    expect(snapshot.minutesByArea['study'], 25);
    expect(() => snapshot.minutesByArea.clear(), throwsUnsupportedError);
    expect(() => snapshot.sessions.clear(), throwsUnsupportedError);
  });
  test('focus malformed fields never partially restore counters', () async {
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString(
        FocusRepository.storageKey,
        jsonEncode({
          ...FocusSnapshot(totalMinutes: 50).toJson(),
          'discoveredPlantIds': [123]
        }));
    final focus = FocusProvider(store: store);
    addTearDown(focus.dispose);
    await focus.ready;
    expect(focus.totalFocusMinutes, 0);
    expect(focus.storageError, isNotNull);
    await focus.retryStorage();
    expect(focus.storageError, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getKeys().any((key) => key
            .startsWith(store.key('${FocusRepository.storageKey}_recovery_'))),
        isTrue);
  });
  test('focus read failure retains queued sessions until retry', () async {
    final store = _ControlledStore();
    final initial = FocusProvider(store: store);
    await initial.ready;
    initial.addCompletedFocusSession(25);
    await initial.flush();
    initial.dispose();
    store.failRead = true;
    final focus = FocusProvider(store: store);
    addTearDown(focus.dispose);
    await focus.ready;
    focus.addCompletedFocusSession(10);
    await expectLater(focus.flush(), throwsStateError);
    store.failRead = false;
    await focus.retryStorage();
    expect(focus.totalFocusMinutes, 35);
    expect(focus.focusSessions, hasLength(2));
    expect(focus.storageError, isNull);
  });
  test('focus rapid reopen sees the latest accepted snapshot', () async {
    final store = AccountLocalStore(userId: 'alice');
    final focus = FocusProvider(store: store);
    await focus.ready;
    focus.addCompletedFocusSession(10);
    focus.addCompletedFocusSession(15);
    focus.dispose();
    final restored = FocusProvider(store: AccountLocalStore(userId: 'alice'));
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.totalFocusMinutes, 25);
    expect(restored.focusSessions, hasLength(2));
  });
  test('calendar rejects invalid values before replacing a valid snapshot',
      () async {
    final store = AccountLocalStore(userId: 'validation');
    final repository = CalendarRepository(store: store);
    await repository
        .save(CalendarSnapshot(cycleStart: day, workEvents: [event('valid')]));
    final original = await store.readString(CalendarRepository.storageKey);
    final invalidEvent = WorkCalendarEvent(
        id: 'invalid',
        title: 'Invalid',
        date: day,
        startMinute: 1500,
        endMinute: 1600,
        reminderMinutes: 0,
        location: '',
        category: 'Work');
    final invalidWorkout = WorkoutCalendarEvent(
        id: 'bad',
        date: day,
        type: 'Running',
        durationMinutes: 30,
        distanceKm: double.nan,
        calories: 0,
        intensity: '',
        notes: '');
    await expectLater(
        repository.save(
            CalendarSnapshot(cycleStart: day, workEvents: [invalidEvent])),
        throwsFormatException);
    await expectLater(
        repository.save(
            CalendarSnapshot(cycleStart: day, workouts: [invalidWorkout])),
        throwsFormatException);
    expect(await store.readString(CalendarRepository.storageKey), original);
  });
  test('overflowing focus durations cannot reach provider date calculations',
      () {
    final json = FocusSnapshot().toJson();
    json['sessions'] = [
      {
        'id': 'bad',
        'startedAt': day.toIso8601String(),
        'durationMinutes': 9007199254740991,
        'completed': true,
        'plantId': 'plant',
        'countryId': 'country',
        'focusAreaId': 'work'
      }
    ];
    expect(() => FocusSnapshot.fromJson(json), throwsFormatException);
  });
}
