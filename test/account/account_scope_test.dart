import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/main.dart';
import 'package:health_tracker_ui/providers/account/auth_provider.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/settings/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/focus/focus_provider.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/session/account_data_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Backend extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>.broadcast();
  @override
  Stream<User?> authStateChanges() => changes.stream;
  @override
  Future<void> signOut() async {
    changes.add(null);
  }
}

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  String get email => '$uid@example.com';
}

class _Probe extends StatelessWidget {
  const _Probe();
  @override
  Widget build(BuildContext context) => MaterialApp(
      home: Builder(
          builder: (context) => Scaffold(
                  body: TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            const Scaffold(body: Text('Private screen')))),
                child: const Text('Open private screen'),
              ))));
}

class _FailingStore extends AccountLocalStore {
  _FailingStore() : super(userId: 'failure-test');
  bool failWrites = true;
  bool failReads = false;
  @override
  Future<String?> readString(String name) => failReads
      ? Future<String?>.error(StateError('Storage unavailable'))
      : super.readString(name);
  @override
  Future<void> writeString(String name, String value) => failWrites
      ? Future<void>.error(StateError('Storage unavailable'))
      : super.writeString(name, value);
  @override
  Future<void> writeStrings(Map<String, String> values) => failWrites
      ? Future<void>.error(StateError('Storage unavailable'))
      : super.writeStrings(values);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('calendar, focus and module settings restore only for their account',
      () async {
    final alice = AccountLocalStore(userId: 'alice');
    final bob = AccountLocalStore(userId: 'bob');
    final calendar = CalendarDataProvider(store: alice);
    final focus = FocusProvider(store: alice);
    final settings = CalendarSettingsProvider(store: alice);
    final features = FeatureSettingsProvider(store: alice);
    await Future.wait(
        [calendar.ready, focus.ready, settings.ready, features.ready]);
    final day = DateTime(2026, 10, 31);
    await calendar.addWorkEvent(WorkCalendarEvent(
        id: 'a',
        title: 'Alice event',
        date: day,
        startMinute: 540,
        endMinute: 600,
        reminderMinutes: 15,
        location: '',
        category: 'Work'));
    focus.addCompletedFocusSession(25);
    features.setSleepEnabled(true);
    await settings.setEnabled(CalendarKind.work, true);
    await settings.select(CalendarKind.work);
    await focus.flush();
    await features.flush();
    calendar.dispose();
    focus.dispose();
    settings.dispose();
    features.dispose();

    final restoredCalendar = CalendarDataProvider(store: alice);
    final restoredFocus = FocusProvider(store: alice);
    final restoredSettings = CalendarSettingsProvider(store: alice);
    final restoredFeatures = FeatureSettingsProvider(store: alice);
    final otherCalendar = CalendarDataProvider(store: bob);
    final otherFocus = FocusProvider(store: bob);
    final otherSettings = CalendarSettingsProvider(store: bob);
    final otherFeatures = FeatureSettingsProvider(store: bob);
    for (final p in [
      restoredCalendar,
      restoredFocus,
      restoredSettings,
      restoredFeatures,
      otherCalendar,
      otherFocus,
      otherSettings,
      otherFeatures
    ]) {
      addTearDown(p.dispose);
    }
    await Future.wait([
      restoredCalendar.ready,
      restoredFocus.ready,
      restoredSettings.ready,
      restoredFeatures.ready,
      otherCalendar.ready,
      otherFocus.ready,
      otherSettings.ready,
      otherFeatures.ready
    ]);
    expect(restoredCalendar.workEventsFor(day).single.title, 'Alice event');
    expect(restoredFocus.totalFocusMinutes, 25);
    expect(restoredSettings.selected, CalendarKind.work);
    expect(restoredFeatures.sleepEnabled, isTrue);
    expect(otherCalendar.workEventsFor(day), isEmpty);
    expect(otherFocus.totalFocusMinutes, 0);
    expect(otherSettings.isEnabled(CalendarKind.work), isFalse);
    expect(otherFeatures.sleepEnabled, isFalse);
  });

  test('editing a module during restore preserves other saved settings',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString('feature_settings_v1',
        '{"period":true,"sleep":false,"workouts":false,"insights":true}');
    final features = FeatureSettingsProvider(store: store);
    addTearDown(features.dispose);
    features.setSleepEnabled(true);
    await features.flush();
    expect(features.periodTrackerEnabled, isTrue);
    expect(features.sleepEnabled, isTrue);
    expect(features.workoutHistoryEnabled, isFalse);
    expect(features.insightsEnabled, isTrue);
    final restored = FeatureSettingsProvider(store: store);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.sleepEnabled, isTrue);
    expect(restored.workoutHistoryEnabled, isFalse);
  });

  testWidgets('switching accounts discards private routes and memory',
      (tester) async {
    final backend = _Backend();
    final auth = AuthProvider(firebaseAuth: backend);
    addTearDown(auth.dispose);
    addTearDown(backend.changes.close);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth, child: const AccountDataScope(child: _Probe())));
    backend.changes.add(_User('alice'));
    await tester.pumpAndSettle();
    var context = tester.element(find.text('Open private screen'));
    final oldHealth = context.read<HealthProvider>();
    oldHealth.addWater(.25);
    await tester.tap(find.text('Open private screen'));
    await tester.pumpAndSettle();
    expect(find.text('Private screen'), findsOneWidget);
    backend.changes.add(_User('bob'));
    await tester.pumpAndSettle();
    expect(find.text('Private screen'), findsNothing);
    context = tester.element(find.text('Open private screen'));
    expect(identical(context.read<HealthProvider>(), oldHealth), isFalse);
    expect(context.read<HealthProvider>().data.water, 0);
    expect(context.read<AccountLocalStore>().userId, 'bob');
    backend.changes.add(null);
    await tester.pumpAndSettle();
    expect(context.mounted, isFalse);
  });
  test('opening an empty calendar does not block explicit legacy import',
      () async {
    SharedPreferences.setMockInitialValues({
      'calendar_feature_data_v1':
          '{"cycleStart":"2026-10-01","cycleLength":28,"periodLength":5,"workEvents":[],"workouts":[],"periodLogs":[]}'
    });
    final store = AccountLocalStore(userId: 'new');
    final calendar = CalendarDataProvider(store: store);
    addTearDown(calendar.dispose);
    await calendar.ready;
    expect(await store.canImportLegacyData(), isTrue);
    await store.importLegacyData();
    final restored = CalendarDataProvider(store: store);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.cycleStart, DateTime(2026, 10, 1));
  });

  testWidgets(
      'real app launches home and replaces it with login after sign-out',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'auth_setup_complete_alice': true, 'alice:profile_name': 'Alice'});
    final backend = _Backend();
    final auth = AuthProvider(firebaseAuth: backend);
    addTearDown(auth.dispose);
    addTearDown(backend.changes.close);
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: auth, child: const AccountDataScope(child: HealthTrackerApp())));
    backend.changes.add(_User('alice'));
    // Home includes perpetual animations, so advance bounded frames.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Alice'), findsWidgets);
    expect(tester.takeException(), isNull);
    backend.changes.add(null);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Alice'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  test('module write failure is reported and a later write can recover',
      () async {
    final store = _FailingStore();
    final features = FeatureSettingsProvider(store: store);
    addTearDown(features.dispose);
    await features.ready;
    features.setSleepEnabled(true);
    await expectLater(features.flush(), throwsStateError);
    expect(features.storageError, isNotNull);
    store.failWrites = false;
    features.setSleepEnabled(false);
    await features.flush();
    final restored = FeatureSettingsProvider(store: store);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.sleepEnabled, isFalse);
  });

  test('failed focus write is reported without an unhandled future', () async {
    final store = _FailingStore();
    final focus = FocusProvider(store: store);
    addTearDown(focus.dispose);
    await focus.ready;
    focus.addCompletedFocusSession(25);
    await expectLater(focus.flush(), throwsStateError);
    expect(focus.storageError, isNotNull);
    store.failWrites = false;
    focus.selectFocusArea('study');
    await focus.flush();
    final restored = FocusProvider(store: store);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.totalFocusMinutes, 25);
  });

  test('storage read failures do not leave providers loading forever',
      () async {
    final store = _FailingStore()..failReads = true;
    final calendar = CalendarDataProvider(store: store);
    final focus = FocusProvider(store: store);
    final features = FeatureSettingsProvider(store: store);
    addTearDown(calendar.dispose);
    addTearDown(focus.dispose);
    addTearDown(features.dispose);
    await Future.wait([calendar.ready, focus.ready, features.ready]);
    expect(calendar.isLoading, isFalse);
    expect(calendar.loadError, isNotNull);
    expect(focus.storageError, isNotNull);
    expect(features.storageError, isNotNull);
  });
  test('clearing the active account leaves the other account intact', () async {
    SharedPreferences.setMockInitialValues({
      'auth_setup_complete_alice': true,
      'auth_setup_complete_bob': true,
      'alice:profile_name': 'Alice',
      'bob:profile_name': 'Bob'
    });
    final backend = _Backend();
    final auth = AuthProvider(firebaseAuth: backend);
    addTearDown(auth.dispose);
    addTearDown(backend.changes.close);
    backend.changes.add(_User('alice'));
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isTrue);
    final alice = AccountLocalStore(userId: 'alice');
    final bob = AccountLocalStore(userId: 'bob');
    await alice.writeString('focus_state_v2', 'alice');
    await bob.writeString('focus_state_v2', 'bob');
    await auth.deleteLocalAccount();
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.dataRevision, 1);
    expect(
        await AccountLocalStore(userId: 'alice').readString('focus_state_v2'),
        isNull);
    expect(await bob.readString('focus_state_v2'), 'bob');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('alice:profile_name'), isNull);
    expect(prefs.getString('bob:profile_name'), 'Bob');
    expect(prefs.getBool('auth_setup_complete_bob'), isTrue);
  });
}
