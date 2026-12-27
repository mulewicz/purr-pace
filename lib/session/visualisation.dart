import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../app/health_tracker_app.dart';
import '../models/calendar/calendar_snapshot.dart';
import '../models/focus/focus_flora_models.dart';
import '../models/focus/focus_snapshot.dart';
import '../models/account/user_profile.dart';
import '../models/settings/settings_models.dart' show CalendarSettingsSnapshot;
import '../providers/settings/app_settings_provider.dart';
import '../providers/calendar/calendar_data_provider.dart';
import '../providers/settings/calendar_settings_provider.dart';
import '../providers/settings/feature_settings_provider.dart';
import '../providers/focus/focus_provider.dart';
import '../providers/health/health_provider.dart';
import '../providers/account/profile_provider.dart';
import '../repositories/account_local_store.dart';
import '../repositories/calendar_repository.dart';
import '../repositories/focus_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/settings_repository.dart';
import '../services/health/health_sync_service.dart';
import '../services/weather/weather_forecast_service.dart';

class Visualisation extends StatefulWidget {
  const Visualisation({super.key, required this.onExit});

  final VoidCallback onExit;

  @override
  State<Visualisation> createState() => _VisualisationState();
}

class _VisualisationState extends State<Visualisation> {
  late final _SampleStore _store = _SampleStore(DateTime.now());
  late final _SampleWeather _weather = _SampleWeather();

  @override
  void dispose() {
    _weather.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider<AccountLocalStore>.value(value: _store),
          ChangeNotifierProvider(
            create: (_) => HealthProvider(
              store: _store,
              samplePoints: healthSyncPoints(_sampleMetrics(DateTime.now())),
            ),
          ),
          ChangeNotifierProvider(create: (_) => FocusProvider(store: _store)),
          ChangeNotifierProvider(
            create: (_) => FeatureSettingsProvider(store: _store),
          ),
          ChangeNotifierProvider(
            create: (_) => ProfileProvider(
              repositoryFactory: (_) => ProfileRepository(store: _store),
            )..setUser(userId: null),
          ),
          ChangeNotifierProvider(
            create: (_) => CalendarSettingsProvider(store: _store),
          ),
          ChangeNotifierProvider(
            create: (_) => AppSettingsProvider(
              repositoryFactory: (_) => AppSettingsRepository(store: _store),
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => CalendarDataProvider(
              store: _store,
              weatherForecastService: _weather,
            )..refreshWeather(),
          ),
        ],
        child: HealthTrackerApp(onExitVisualisation: widget.onExit),
      );
}

class _SampleStore extends AccountLocalStore {
  _SampleStore(DateTime now) : super.guest() {
    final today = calendarDateOnly(now);
    final studySessions = [
      for (var index = 0; index < 66; index++)
        FocusSession(
          id: 'sample-focus-$index',
          startedAt: DateTime(today.year, today.month,
              today.day - 1 - index ~/ 3, 9 + (index % 3) * 2),
          durationMinutes: 25,
          completed: true,
          plantId: 'japan-cherry-blossom',
          countryId: 'japan',
          focusAreaId: 'study',
        ),
    ];
    DateTime day(int offset) =>
        DateTime(today.year, today.month, today.day + offset);
    _values.addAll({
      CalendarSettingsRepository.storageKey: jsonEncode(
        CalendarSettingsSnapshot(
          enabled: CalendarKind.values.toSet(),
          selected: CalendarKind.work,
        ).toJson(),
      ),
      FocusRepository.storageKey: jsonEncode(FocusSnapshot(
        selectedArea: 'study',
        totalMinutes: 1650,
        sessionsCompleted: studySessions.length,
        sessions: studySessions,
        discoveredPlantIds: const ['japan-cherry-blossom'],
        plantMinutes: const {'japan-cherry-blossom': 1650},
      ).toJson()),
      ProfileRepository.storageKey: jsonEncode(UserProfile(
        displayName: 'Alex',
        email: 'alex@example.com',
        age: 24,
        heightCm: 172,
        weightKg: 65,
        healthGoals: const ['Move more', 'Sleep better'],
      ).toJson()),
      CalendarRepository.storageKey: jsonEncode(CalendarSnapshot(
        cycleStart: day(-2),
        periodLogs: [
          for (final offset in [-2, -1, 0])
            PeriodLog(
              date: day(offset),
              startsPeriod: offset == -2,
              symptoms: const ['Cramps'],
              mood: 'Calm',
              cramps: offset == 0 ? 1 : 2,
              flow: offset == 0 ? 'Light' : 'Medium',
              energy: 3,
              notes: 'Sample entry',
            ),
          for (final offset in [-58, -30])
            PeriodLog(
              date: day(offset),
              symptoms: const [],
              mood: '',
              cramps: 0,
              flow: 'Medium',
              energy: 0,
              notes: '',
              startsPeriod: true,
            ),
          for (final offset in [-61, -33, -5])
            PeriodLog(
              date: day(offset),
              symptoms: const ['Headache', 'Low energy'],
              mood: '',
              cramps: 0,
              flow: 'None',
              energy: 0,
              notes: '',
            ),
        ],
        workEvents: [
          WorkCalendarEvent(
            id: 'demo-event',
            title: 'Study session',
            date: today,
            startMinute: 600,
            endMinute: 650,
            reminderMinutes: 10,
            location: 'Library',
            category: 'Study',
          ),
          for (final (offset, title) in [
            (-2, 'Team meeting'),
            (2, 'Project deadline')
          ])
            WorkCalendarEvent(
              id: 'demo-event-$offset',
              title: title,
              date: day(offset),
              startMinute: 840,
              endMinute: 885,
              reminderMinutes: 15,
              location: 'Campus',
              category: 'Work',
            ),
        ],
        workouts: [
          for (var index = 0; index < 3; index++)
            WorkoutCalendarEvent(
              id: 'demo-run-$index',
              date: DateTime(today.year, today.month, today.day - index * 2),
              type: index == 1 ? 'Cycling' : 'Running',
              durationMinutes: 32 + index * 4,
              distanceKm: 4.2 + index,
              calories: 230 + index * 25,
              intensity: 'Moderate',
              notes: 'Sample workout',
            ),
        ],
      ).toJson()),
    });
  }

  final _values = <String, Object>{};

  @override
  Future<String?> readString(String name) async => _values[name] as String?;
  @override
  Future<bool?> readBool(String name) async => _values[name] as bool?;
  @override
  Future<List<String>?> readStringList(String name) async =>
      _values[name] as List<String>?;
  @override
  Future<void> writeString(String name, String value) async =>
      _values[name] = value;
  @override
  Future<void> writeBool(String name, bool value) async =>
      _values[name] = value;
  @override
  Future<void> writeStringList(String name, List<String> value) async =>
      _values[name] = List.of(value);
  @override
  Future<void> writeStrings(Map<String, String> values) async =>
      _values.addAll(values);
  @override
  Future<void> flush() async {}
  @override
  Future<Map<String, Object>> readLegacyProfileValues() async => {};
  @override
  Future<Map<String, Object>> readLegacyAppSettingsValues() async => {};
}

class _SampleWeather extends WeatherForecastService {
  @override
  Future<List<WeatherForecastDay>> fetchLocalForecast() async {
    final now = DateTime.now();
    return [
      for (var offset = 0; offset < 7; offset++)
        WeatherForecastDay(
          date: DateTime(now.year, now.month, now.day + offset),
          temperature: 16 + offset % 4,
          precipitation: 10 + offset * 3,
          windKph: 12,
          uv: 3,
          weatherCode: offset.isEven ? 1 : 2,
        ),
    ];
  }
}

List<Map<String, dynamic>> _sampleMetrics(DateTime now) {
  final records = <Map<String, dynamic>>[];
  void add(String type, num value, DateTime start, DateTime end) {
    records.add({
      'id': 'sample-${records.length}',
      'type': type,
      'value': value,
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
      'source': 'Sample data',
    });
  }

  for (var index = 0; index < 7; index++) {
    final day = DateTime(now.year, now.month, now.day - index);
    final end = index == 0 ? now : day.add(const Duration(hours: 20));
    for (final (type, value) in [
      ('step_count', [7860, 9320, 6450, 10730, 8100, 7250, 8940][index]),
      ('active_energy_burned', 365 + index * 13),
      ('distance_walking_running', 5240 + index * 190),
      ('flights_climbed', 8 + index % 4),
      ('apple_exercise_time', 34 + index),
    ]) {
      add(type, value, day, end);
    }
    add('resting_heart_rate', 61 + index % 3, end, end);
    add('heart_rate', 72 + index, end, end);
    add('heart_rate', 96 - index, end, end);
    final wake = DateTime(day.year, day.month, day.day, 7);
    var start = wake.subtract(const Duration(hours: 8));
    for (var i = 0; i < 96; i++) {
      final time = start.add(Duration(minutes: i * 5));
      final wave = [0, 3, 5, 2, -2, -4, -1, 1][(i ~/ 4 + index) % 8];
      add('heart_rate', 61 + wave + (i * 7 % 9) + (i == 42 ? 19 : 0), time,
          time);
      add('respiratory_rate',
          16 + wave * .3 + (i * 3 % 7) * .4 + (i == 68 ? 5 : 0), time, time);
    }
    for (final (value, minutes) in [
      (3, 60),
      (4, 95),
      (3, 120),
      (5, 85),
      (3, 120)
    ]) {
      final next = start.add(Duration(minutes: minutes));
      add('sleep_analysis', value, start, next);
      start = next;
    }
  }
  return records;
}
