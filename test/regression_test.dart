import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:health_tracker_ui/providers/app_settings_provider.dart';
import 'package:health_tracker_ui/providers/auth_provider.dart';
import 'package:health_tracker_ui/providers/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/focus_provider.dart';
import 'package:health_tracker_ui/providers/health_provider.dart';
import 'package:health_tracker_ui/providers/profile_provider.dart';
import 'package:health_tracker_ui/screens/app_gateway.dart';
import 'package:health_tracker_ui/services/weather_forecast_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>.broadcast();
  @override
  Stream<User?> authStateChanges() => changes.stream;
}

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  String get email => '$uid@example.com';
}

class _Health extends Health {
  _Health({this.heartRateAt});

  final DateTime? heartRateAt;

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
    final measuredAt = heartRateAt;
    return [
      if (measuredAt != null &&
          types.contains(HealthDataType.HEART_RATE) &&
          !measuredAt.isBefore(startTime) &&
          !measuredAt.isAfter(endTime))
        HealthDataPoint(
          uuid: 'pulse',
          value: NumericHealthValue(numericValue: 72),
          type: HealthDataType.HEART_RATE,
          unit: HealthDataUnit.BEATS_PER_MINUTE,
          dateFrom: measuredAt,
          dateTo: measuredAt,
          sourcePlatform: HealthPlatformType.appleHealth,
          sourceDeviceId: 'watch',
          sourceId: 'test',
          sourceName: 'test',
        ),
      for (final type in types)
        if (type == HealthDataType.ACTIVE_ENERGY_BURNED ||
            type == HealthDataType.FLIGHTS_CLIMBED ||
            type == HealthDataType.STEPS)
          HealthDataPoint(
            uuid: type.name,
            value: NumericHealthValue(
                numericValue:
                    type == HealthDataType.ACTIVE_ENERGY_BURNED ? 250 : 8),
            type: type,
            unit: type == HealthDataType.ACTIVE_ENERGY_BURNED
                ? HealthDataUnit.KILOCALORIE
                : HealthDataUnit.COUNT,
            dateFrom: endTime.subtract(const Duration(minutes: 1)),
            dateTo: endTime,
            sourcePlatform: HealthPlatformType.appleHealth,
            sourceDeviceId: 'test',
            sourceId: 'test',
            sourceName: 'test',
          ),
    ];
  }
}

Map<String, dynamic> _calendarState() => {
      'cycleStart': '2026-03-28',
      'cycleLength': 28,
      'periodLength': 5,
      'workEvents': [],
      'workouts': [],
      'periodLogs': [],
    };
Map<String, dynamic> _forecast() => {
      'daily': {
        'time': ['2026-10-29'],
        'temperature_2m_max': [15.5],
        'precipitation_probability_max': [20],
        'wind_speed_10m_max': [12],
        'uv_index_max': [2],
        'weather_code': [1],
      }
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('settings reload and persist separately for each user', () async {
    final settings = AppSettingsProvider();
    addTearDown(settings.dispose);
    await settings.ready;
    await settings.setUserId('alice');
    await settings.setThemeMode(ThemeMode.dark);
    await settings.setUserId('bob');
    expect(settings.themeMode, ThemeMode.light);
    await settings.setUserId('alice');
    expect(settings.themeMode, ThemeMode.dark);
  });

  test('profile write keeps original account and values across a switch',
      () async {
    final profile = ProfileProvider();
    addTearDown(profile.dispose);
    await profile.setUser(userId: 'alice');
    final write = profile.updatePersonalData(
        name: 'Alice',
        email: 'alice@example.com',
        age: 30,
        heightCm: 170,
        weightKg: 60);
    final change = profile.setUser(userId: 'bob');
    await Future.wait([write, change]);
    expect(profile.userId, 'bob');
    expect(profile.displayName, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('bob:profile_name'), isNull);
    await profile.setUser(userId: 'alice');
    // An operation superseded before it starts must not affect either user.
    expect(profile.displayName, isEmpty);
  });

  test('rapid profile loads keep the most recent account', () async {
    SharedPreferences.setMockInitialValues(
        {'alice:profile_name': 'Alice', 'bob:profile_name': 'Bob'});
    final profile = ProfileProvider();
    addTearDown(profile.dispose);
    await Future.wait(
        [profile.setUser(userId: 'alice'), profile.setUser(userId: 'bob')]);
    expect(profile.userId, 'bob');
    expect(profile.displayName, 'Bob');
  });

  test('authentication ignores stale setup reads after sign-out', () async {
    final backend = _Auth();
    final auth = AuthProvider(firebaseAuth: backend);
    addTearDown(auth.dispose);
    addTearDown(backend.changes.close);
    backend.changes.add(_User('alice'));
    backend.changes.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.setupComplete, isFalse);
    expect(auth.isLoading, isFalse);
  });

  testWidgets('gateway binds profile and settings after authentication changes',
      (tester) async {
    final backend = _Auth();
    final auth = AuthProvider(firebaseAuth: backend);
    final settings = AppSettingsProvider();
    final profile = ProfileProvider();
    addTearDown(backend.changes.close);
    addTearDown(auth.dispose);
    addTearDown(settings.dispose);
    addTearDown(profile.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: profile),
      ChangeNotifierProvider(create: (_) => FeatureSettingsProvider()),
      ChangeNotifierProvider(create: (_) => CalendarSettingsProvider()),
    ], child: const MaterialApp(home: AppGateway())));
    backend.changes.add(null);
    await tester.pumpAndSettle();
    backend.changes.add(_User('alice'));
    await tester.pumpAndSettle();
    expect(profile.userId, 'alice');
    expect(settings.userId, 'alice');
    expect(find.text('STEP 1 OF 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('calendar restores invalid JSON without failing startup', () async {
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': '{broken'});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.isLoading, isFalse);
    expect(data.loadError, isNotNull);
    expect(data.cycleDayFor(DateTime(2026, 10, 29)), inInclusiveRange(1, 28));
  });

  test('calendar rejects zero-length cycles atomically', () async {
    final state = _calendarState()..['cycleLength'] = 0;
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(state)});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.cycleLength, 28);
    expect(data.loadError, isNotNull);
  });

  test('calendar counts calendar days across daylight saving changes',
      () async {
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(_calendarState())});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.cycleDayFor(DateTime(2026, 3, 30)), 3);
  });

  test('adding an event during startup waits for existing data', () async {
    final state = _calendarState();
    final date = DateTime(2026, 10, 29);
    WorkCalendarEvent event(String id) => WorkCalendarEvent(
        id: id,
        title: id,
        date: date,
        startMinute: 540,
        endMinute: 600,
        reminderMinutes: 15,
        location: '',
        category: 'Work');
    state['workEvents'] = [event('saved').toJson()];
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(state)});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.addWorkEvent(event('new'));
    expect(data.workEventsFor(date).map((e) => e.id),
        containsAll(['saved', 'new']));
  });

  test('weather parser handles a valid forecast', () {
    final day =
        WeatherForecastService.parseForecast(jsonEncode(_forecast())).single;
    expect(day.temperature, 16);
    expect(day.date, DateTime(2026, 10, 29));
  });
  for (final malformed in [
    'null',
    '{}',
    '{broken',
    jsonEncode({
      'daily': {
        'time': ['2026-10-29']
      }
    })
  ]) {
    test('weather parser reports malformed response $malformed', () {
      expect(() => WeatherForecastService.parseForecast(malformed),
          throwsA(isA<WeatherForecastException>()));
    });
  }
  test('weather parser rejects mismatched daily arrays', () {
    final payload = _forecast();
    (payload['daily'] as Map<String, dynamic>)['uv_index_max'] = <num>[];
    expect(() => WeatherForecastService.parseForecast(jsonEncode(payload)),
        throwsA(isA<WeatherForecastException>()));
  });

  test('Apple Health calories exclude flights climbed', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final provider = HealthProvider(health: _Health());
    addTearDown(provider.dispose);
    await Future<void>.delayed(Duration.zero);
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.weeklyCalories.last, 250);
    expect(provider.weeklyFloors.last, 8);
  });

  test('Apple Health shows the latest pulse when today has no measurement',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final now = DateTime(2026, 11, 29, 12);
    final measuredAt = now.subtract(const Duration(days: 1));
    final provider = HealthProvider(
        health: _Health(heartRateAt: measuredAt), now: () => now);
    addTearDown(provider.dispose);

    await provider.ready;
    expect(await provider.connectAppleHealth(), isTrue);
    expect(provider.currentHeartRate, 72);
    expect(provider.lastHeartRateMeasuredAt, measuredAt);
    expect(provider.todayHeartRateMin, isNull);
  });

  test('manual health values reject negative and non-finite input', () {
    final provider = HealthProvider();
    addTearDown(provider.dispose);
    provider.addWater(0.25);
    provider.addWater(-1);
    provider.addWater(double.nan);
    provider.updateSteps(-10);
    provider.updateWaterGoal(0);
    expect(provider.data.water, 0.25);
    expect(provider.data.steps, 0);
    expect(provider.data.waterGoal, 2);
    expect(provider.waterHistory, hasLength(1));
    provider.resetDailyData();
    expect(provider.waterHistory, isEmpty);
  });

  testWidgets('focus timer uses elapsed time when callbacks are delayed',
      (tester) async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await tester.pump();
    await focus.ready;
    focus.start();
    now = now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(seconds: 1));
    expect(focus.remaining, const Duration(minutes: 15));
    focus.pause();
    now = now.add(const Duration(minutes: 20));
    focus.start();
    now = now.add(const Duration(minutes: 15));
    await tester.pump(const Duration(seconds: 1));
    expect(focus.isRunning, isFalse);
    expect(focus.sessionsCompleted, 1);
    expect(focus.remaining, FocusProvider.sessionLength);
  });

  testWidgets('focus only credits full sessions and allows a short return',
      (tester) async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await tester.pump();
    await focus.ready;
    focus.start();
    now = now.add(const Duration(minutes: 2));
    expect(focus.leaveFocus(), isTrue);
    now = now.add(const Duration(seconds: 4));
    expect(focus.returnToFocus(), isNull);
    expect(focus.remaining, const Duration(minutes: 23));
    expect(focus.leaveFocus(), isTrue);
    now = now.add(const Duration(seconds: 5));
    expect(focus.returnToFocus(), const Duration(minutes: 2));
    expect(focus.sessionsCompleted, 0);
    focus.start();
    now = now.add(const Duration(minutes: 10));
    expect(focus.finish(), const Duration(minutes: 10));
    expect(focus.sessionsCompleted, 0);
    focus.start();
    now = now.add(FocusProvider.sessionLength);
    await tester.pump(const Duration(seconds: 1));
    expect(focus.sessionsCompleted, 1);
  });

  test('focus statistics roll over at midnight and after seven days', () async {
    var now = DateTime(2026, 10, 29, 12);
    final focus = FocusProvider(now: () => now);
    addTearDown(focus.dispose);
    await focus.ready;
    focus.addCompletedFocusSession(25);
    expect(focus.todayFocusMinutes, 25);
    expect(focus.currentStreak, 1);
    now = DateTime(2026, 10, 30, 12);
    expect(focus.todayFocusMinutes, 0);
    expect(focus.weeklyMinutes[5], 25);
    focus.addCompletedFocusSession(30);
    expect(focus.currentStreak, 2);
    now = DateTime(2026, 11, 6, 12);
    expect(focus.focusMinutesThisWeek, 0);
    expect(focus.currentStreak, 0);
    expect(focus.totalFocusMinutes, 55);
  });

  test('async restores do not notify disposed providers', () async {
    final settings = AppSettingsProvider();
    final calendar = CalendarDataProvider();
    final focus = FocusProvider();
    settings.dispose();
    calendar.dispose();
    focus.dispose();
    await Future.wait([settings.ready, calendar.ready, focus.ready]);
  });
  test('focus startup actions preserve already saved sessions', () async {
    final original = FocusProvider();
    await original.ready;
    original.addCompletedFocusSession(25);
    await Future<void>.delayed(Duration.zero);
    final restored = FocusProvider();
    restored.addCompletedFocusSession(10);
    await restored.ready;
    expect(restored.totalFocusMinutes, 35);
    expect(restored.focusSessions, hasLength(2));
    original.dispose();
    restored.dispose();
  });

  test('invalid saved focus state cannot partially restore counters', () async {
    SharedPreferences.setMockInitialValues({
      'guest_v1/focus_state_v2': jsonEncode({
        'todayMinutes': 90,
        'totalMinutes': -10,
        'weeklyMinutes': [1, 2],
      })
    });
    final focus = FocusProvider();
    addTearDown(focus.dispose);
    await focus.ready;
    expect(focus.totalFocusMinutes, 0);
    expect(focus.todayFocusMinutes, 0);
  });
}
