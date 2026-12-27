import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

import '../../models/health/health_data.dart';
import '../../models/health/metric_history.dart';
import '../../services/health/step_history_reader.dart';
import '../../services/health/apple_health_export.dart';
import '../../services/health/health_sync_service.dart';
import '../../services/health/imported_activity_summary.dart';
import '../../models/health/local_health_state.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/local_health_repository.dart';
import '../../services/platform/native_device_channel.dart';
import '../shared/lifecycle_change_notifier.dart';

export '../../models/health/local_health_state.dart' show WaterIntakeEntry;

class AppleHealthWorkout {
  const AppleHealthWorkout({
    required this.id,
    required this.title,
    required this.startedAt,
    required this.duration,
    required this.distanceKm,
    required this.calories,
  });

  final String id;
  final String title;
  final DateTime startedAt;
  final Duration duration;
  final double distanceKm;
  final int calories;
}

class SleepSummary {
  const SleepSummary({
    this.asleep = Duration.zero,
    this.deep = Duration.zero,
    this.rem = Duration.zero,
    this.light = Duration.zero,
    this.awake = Duration.zero,
    this.bedtime,
    this.wakeTime,
  });

  final Duration asleep;
  final Duration deep;
  final Duration rem;
  final Duration light;
  final Duration awake;
  final DateTime? bedtime;
  final DateTime? wakeTime;

  bool get hasData => asleep > Duration.zero;
}

enum SleepStageKind { awake, rem, light, deep }

class SleepStageSegment {
  const SleepStageSegment({
    required this.stage,
    required this.start,
    required this.end,
  });

  final SleepStageKind stage;
  final DateTime start;
  final DateTime end;
}

class SleepNightSummary {
  const SleepNightSummary({
    required this.day,
    required this.summary,
  });

  final DateTime day;
  final SleepSummary summary;
}

class HealthProvider extends LifecycleChangeNotifier {
  HealthProvider(
      {Health? health,
      AccountLocalStore? store,
      LocalHealthRepository? repository,
      StepHistoryReader? stepHistoryReader,
      DateTime Function()? now,
      List<HealthDataPoint>? samplePoints})
      : _health = health ?? Health(),
        _store = store ?? AccountLocalStore.guest(),
        _now = now ?? DateTime.now,
        _isVisualisation = samplePoints != null {
    _repository = repository ?? LocalHealthRepository(store: _store);
    _stepHistoryReader =
        stepHistoryReader ?? AppleHealthStepHistoryReader(health: _health);
    _day = _now().toLocal();
    ready = _loadLocalState();
    if (samplePoints != null) {
      ready = ready.then((_) {
        if (isDisposed) return;
        _importedAppleHealth = samplePoints;
        _lastAppleHealthImport = _now();
        _applyAppleHealthImport();
        _data = _data.copyWith(temperature: 36.6);
        addWater(.25);
        addWater(.5);
        addWater(.5);
        _isRestoringAppleHealth = false;
        notifyListeners();
      });
      return;
    }
    unawaited(ready
        .then((_) =>
            kIsWeb ? _restoreWebHealth() : _restoreAppleHealthConnection())
        .catchError((Object error) {
      if (isDisposed) return;
      _syncError = 'Apple Health could not be restored. Try again.';
    }).whenComplete(() {
      _isRestoringAppleHealth = false;
      if (!isDisposed) notifyListeners();
    }));
  }

  final bool _isVisualisation;
  final Health _health;
  late final StepHistoryReader _stepHistoryReader;
  Map<DateTime, int> _stepCounts = {};
  bool _hasStepMeasurementToday = false;
  String? _stepHistoryError;
  String? get stepHistoryError => _stepHistoryError;
  bool get supportsAppleHealth =>
      !_isVisualisation &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.iOS;
  List<DateTime> get stepHistoryDates {
    refreshDay(notify: false);
    return recentMetricDates(_now().toLocal());
  }

  List<int?> get weeklySteps {
    final dates = stepHistoryDates;
    return List.unmodifiable([
      for (var i = 0; i < dates.length; i++)
        i == 6
            ? (_hasStepMeasurementToday ? _data.steps : null)
            : _stepCounts[dates[i]]
    ]);
  }

  int? get bestRecordedStepDay {
    final values = weeklySteps.whereType<int>().toList();
    return values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);
  }

  int? get averageRecordedSteps {
    final values = weeklySteps.whereType<int>().toList();
    return values.isEmpty
        ? null
        : (values.fold<int>(0, (sum, value) => sum + value) / values.length)
            .round();
  }

  Future<void> retryStepHistory() async {
    if (_appleHealthConnected) {
      await refreshAppleHealth();
    } else {
      await connectAppleHealth();
    }
  }

  final AccountLocalStore _store;
  final DateTime Function() _now;
  late final LocalHealthRepository _repository;
  LocalHealthState _local = LocalHealthState();
  late DateTime _day;
  late Future<void> ready;
  bool _isRestoringLocal = true;
  bool _localLoadFailed = false;
  bool _hasUnsavedChanges = false;
  int _localRevision = 0;
  String? _storageError;
  final List<LocalHealthState Function(LocalHealthState)> _pendingLocalEdits =
      [];
  Future<void> _latestSave = Future<void>.value();

  bool get isLoadingLocal => _isRestoringLocal;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  String? get storageError => _storageError;

  Future<void> _loadLocalState() async {
    _isRestoringLocal = true;
    try {
      final loaded = await _repository.load();
      var restored = loaded.state;
      for (final edit in _pendingLocalEdits) {
        restored = edit(restored);
      }
      final hadEdits = _pendingLocalEdits.isNotEmpty;
      _pendingLocalEdits.clear();
      _local = restored;
      _localLoadFailed = false;
      _storageError = loaded.hadInvalidData
          ? 'Some saved health data could not be read. Check your entries and retry.'
          : null;
      _applyLocalToData();
      if (hadEdits) _scheduleLocalSave();
    } catch (_) {
      // Do not replace an unreadable store with defaults. Retain the edit
      // journal and replay it over the original data when loading succeeds.
      _localLoadFailed = true;
      _storageError =
          'Could not load saved health data. Your changes are kept here. Try again.';
    } finally {
      _isRestoringLocal = false;
      notifyListeners();
    }
  }

  void _editLocal(LocalHealthState Function(LocalHealthState) edit) {
    if (isDisposed) return;
    refreshDay(notify: false);
    _local = edit(_local);
    _localRevision++;
    _hasUnsavedChanges = true;
    if (_isRestoringLocal || _localLoadFailed) {
      _pendingLocalEdits.add(edit);
    } else {
      _scheduleLocalSave();
    }
    _applyLocalToData();
    notifyListeners();
  }

  void _applyLocalToData() {
    _data = _data.copyWith(
      water: _local.waterMlFor(_now()) / 1000,
      stepsGoal: _local.stepsGoal,
      caloriesGoal: _local.caloriesGoal,
      waterGoal: _local.waterGoal,
    );
    _manualEntriesEnabled = _local.manualEntriesEnabled;
    _hydrationRemindersEnabled = _local.remindersEnabled;
    _hydrationReminderMinutes = _local.reminderMinutes;
  }

  void _scheduleLocalSave() {
    final snapshot = _local;
    final revision = _localRevision;
    // Enqueue each snapshot now, rather than deferring it behind a provider
    // future. A newly created provider must see the latest accepted edit.
    final operation = _repository.save(snapshot);
    _latestSave = operation;
    unawaited(operation.then<void>((_) {
      if (revision == _localRevision) {
        _hasUnsavedChanges = false;
        _storageError = null;
        notifyListeners();
      }
    }, onError: (Object error, StackTrace stack) {
      _hasUnsavedChanges = true;
      _storageError =
          'Could not save health data. Your changes are kept here. Try again.';
      notifyListeners();
    }));
  }

  Future<void> flush() async {
    await ready;
    if (_localLoadFailed) throw StateError('Saved health data is unavailable.');
    await _latestSave;
    await _repository.flush();
  }

  Future<void> retryLocalSave() async {
    await ready;
    if (isDisposed) return;
    if (_localLoadFailed) {
      ready = _loadLocalState();
      await ready;
      if (_localLoadFailed) {
        throw StateError('Saved health data is unavailable.');
      }
    }
    _scheduleLocalSave();
    await flush();
  }

  Duration get timeUntilNextDay {
    final now = _now().toLocal();
    return DateTime(now.year, now.month, now.day + 1).difference(now);
  }

  /// Use local calendar dates, so daylight-saving days may be 23 or 25 hours.
  void refreshDay({bool notify = true}) {
    if (isDisposed || sameHealthDay(_day, _now())) return;
    _day = _now().toLocal();
    _clearDailyMeasurements();
    final dates = recentMetricDates(_day);
    _stepCounts.removeWhere((date, _) => !dates.contains(date));
    _applyLocalToData();
    if (_importedAppleHealth.isNotEmpty || _healthSyncPoints.isNotEmpty) {
      _applyAppleHealthImport();
    }
    if (notify) notifyListeners();
  }

  void _clearDailyMeasurements() {
    _data = _data.copyWith(
        heartRate: 0,
        temperature: 0,
        steps: 0,
        calories: 0,
        water: 0,
        distanceKm: 0,
        activeMinutes: 0,
        floors: 0);
    _hasStepMeasurementToday = false;
    _manualWorkoutMinutes = 0;
    _currentHeartRate = null;
    _lastHeartRateMeasuredAt = null;
    _restingHeartRate = null;
    _todayHeartRateMin = null;
    _todayHeartRateMax = null;
    _lastSyncedAt = null;
    _syncError = null;
    _weeklyCalories = List.filled(7, 0);
    _weeklyFloors = List.filled(7, 0);
    _weeklyHeartRate = List.filled(7, null);
    _sleepSummary = const SleepSummary();
    _sleepStages = const [];
    _nightRates = const [];
    _dailyBreathing = null;
    _hasBreathingSamples = false;
    _weeklySleep = const [];
  }

  static const _appleHealthConnectedKey = 'apple_health_connected';

  HealthData _data = const HealthData(
    heartRate: 0,
    steps: 0,
    calories: 0,
    temperature: 0,
    water: 0,
    stepsGoal: 10000,
    caloriesGoal: 500,
    waterGoal: 2.0,
    distanceKm: 0,
    activeMinutes: 0,
    floors: 0,
    streakDays: 0,
    activeDaysThisWeek: 0,
  );

  HealthData get data {
    refreshDay(notify: false);
    return _data;
  }

  bool get hasBodyTemperature => _data.temperature > 0;

  bool _healthPermissionGranted = false;
  bool get healthPermissionGranted => _healthPermissionGranted;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  bool _appleHealthConnected = false;
  bool get appleHealthConnected => _appleHealthConnected;
  bool get hasHealthData => _lastSyncedAt != null && _syncError == null;

  bool _isRestoringAppleHealth = true;
  bool get shouldOfferAppleHealthConnection =>
      supportsAppleHealth && !_isRestoringAppleHealth && !_appleHealthConnected;

  bool _manualEntriesEnabled = true;
  bool get manualEntriesEnabled => _manualEntriesEnabled;

  DateTime? _lastSyncedAt;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  String? _syncError;
  String? get syncError => _syncError;

  List<AppleHealthWorkout> _appleHealthWorkouts = const [];
  List<AppleHealthWorkout> get appleHealthWorkouts =>
      List.unmodifiable(_appleHealthWorkouts);

  List<HealthDataPoint> _nativeWorkoutSamples = const [];
  List<HealthDataPoint> _nativeStepSamples = const [];

  List<HealthDataPoint> get _importSamples =>
      _healthSyncPoints.isEmpty ? _importedAppleHealth : _healthSyncPoints;

  List<int?> get hourlySteps {
    final today = _now().toLocal();
    final source =
        _nativeStepSamples.isEmpty ? _importSamples : _nativeStepSamples;
    final samples = source
        .where((point) =>
            point.type == HealthDataType.STEPS &&
            !point.uuid.startsWith('healthkit:aggregate:'))
        .toList();
    return List.generate(
        24,
        (hour) => importedActivityTotalForInterval(
              samples,
              DateTime(today.year, today.month, today.day, hour),
              DateTime(today.year, today.month, today.day, hour + 1),
            )?.round());
  }

  ({int? current, int? previousAverage}) get sleepingHeartRate {
    int? average(SleepSummary sleep) {
      final bedtime = sleep.bedtime;
      final wakeTime = sleep.wakeTime;
      if (bedtime == null || wakeTime == null) return null;
      return workoutMeasurements(bedtime, wakeTime).averageBpm;
    }

    final previous = _weeklySleep
        .where((night) => !sameHealthDay(night.day, _day))
        .map((night) => average(night.summary))
        .whereType<int>()
        .toList();
    return (
      current: average(_sleepSummary),
      previousAverage: previous.isEmpty
          ? null
          : (previous.reduce((a, b) => a + b) / previous.length).round(),
    );
  }

  ({int? calories, int? averageBpm}) workoutMeasurements(
      DateTime start, DateTime end) {
    final source = kIsWeb
        ? (_healthSyncPoints.isEmpty ? _importedAppleHealth : _healthSyncPoints)
        : (_nativeWorkoutSamples.isEmpty
            ? _importedAppleHealth
            : _nativeWorkoutSamples);
    final samples = source.where((point) =>
        !point.uuid.startsWith('healthkit:aggregate:') &&
        !point.dateFrom.isBefore(start) &&
        !point.dateTo.isAfter(end));
    final pulse = samples
        .where((point) => point.type == HealthDataType.HEART_RATE)
        .map(_numericValue)
        .where((value) => value > 0)
        .toList();
    final energy = samples
        .where((point) => point.type == HealthDataType.ACTIVE_ENERGY_BURNED)
        .toList();
    final workout = _appleHealthWorkouts
        .where((item) =>
            item.startedAt.difference(start).inSeconds.abs() <= 60 &&
            item.startedAt.add(item.duration).difference(end).inSeconds.abs() <=
                60 &&
            item.calories > 0)
        .firstOrNull;
    final firstDay = DateTime(start.year, start.month, start.day);
    final lastDay = DateTime(end.year, end.month, end.day);
    final calories = workout?.calories ??
        (energy.isEmpty
            ? null
            : [
                for (var day = firstDay;
                    !day.isAfter(lastDay);
                    day = DateTime(day.year, day.month, day.day + 1))
                  importedActivityTotal(energy, day) ?? 0,
              ].fold<double>(0, (a, b) => a + b).round());
    return (
      calories: calories,
      averageBpm: pulse.isEmpty
          ? null
          : (pulse.reduce((a, b) => a + b) / pulse.length).round(),
    );
  }

  List<({DateTime time, double value, bool breathing})> _nightRates = const [];

  List<({DateTime time, double value})> nightRates({required bool breathing}) =>
      [
        for (final rate in _nightRates)
          if (rate.breathing == breathing) (time: rate.time, value: rate.value),
      ];

  double? _dailyBreathing;
  bool _hasBreathingSamples = false;

  String get breathingHint {
    if (_sleepSummary.bedtime == null || _sleepSummary.wakeTime == null) {
      return 'Sync sleep stages to see your overnight breathing rate.';
    }
    final daily = _dailyBreathing;
    if (daily != null) {
      return 'Daily average on the day you woke up: ${daily.toStringAsFixed(1)} breaths/min. '
          'A daily average cannot show changes during sleep. Use Sync Last 24 Hours in HealthSync for individual readings.';
    }
    if (_hasBreathingSamples) {
      return 'Breathing readings received, but none during the recorded sleep stages for this night.';
    }
    return _healthSyncPoints.isNotEmpty
        ? 'No individual breathing readings received from HealthSync. Enable Respiratory Rate, allow access in Apple Health and run Sync Last 24 Hours.'
        : 'No breathing readings received. Check Respiratory Rate access or import an Apple Health export with breathing data.';
  }

  void _collectNightRates(Iterable<HealthDataPoint> points) {
    final start = _sleepSummary.bedtime;
    final end = _sleepSummary.wakeTime;
    _nightRates = [];
    _dailyBreathing = null;
    _hasBreathingSamples = false;
    if (start == null || end == null) return;
    for (final point in points) {
      final breathing = point.type == HealthDataType.RESPIRATORY_RATE;
      if (!breathing && point.type != HealthDataType.HEART_RATE) continue;
      final value = _numericValue(point);
      if (!value.isFinite || value <= 0) continue;
      if (point.uuid.startsWith('healthkit:aggregate:')) {
        if (breathing && sameHealthDay(point.dateFrom, end)) {
          _dailyBreathing = value;
        }
        continue;
      }
      if (breathing) _hasBreathingSamples = true;
      final duration = point.dateTo.difference(point.dateFrom);
      if (duration.isNegative) continue;
      // Use the centre of a breathing interval rather than its leading edge.
      final time =
          breathing ? point.dateFrom.add(duration ~/ 2) : point.dateFrom;
      if (time.isBefore(start) || !time.isBefore(end)) continue;
      bool covers(SleepStageSegment s) =>
          !time.isBefore(s.start) && time.isBefore(s.end);
      if (!_sleepStages.any(covers) ||
          _sleepStages
              .any((s) => s.stage == SleepStageKind.awake && covers(s))) {
        continue;
      }
      _nightRates.add((time: time, value: value, breathing: breathing));
    }
  }

  SleepSummary _sleepSummary = const SleepSummary();
  SleepSummary get sleepSummary => _sleepSummary;

  List<SleepStageSegment> _sleepStages = const [];
  List<SleepStageSegment> get sleepStages => List.unmodifiable(_sleepStages);

  List<SleepNightSummary> _weeklySleep = const [];
  List<SleepNightSummary> get weeklySleep => List.unmodifiable(_weeklySleep);

  List<int> _weeklyCalories = List.filled(7, 0);
  List<int> get weeklyCalories => List.unmodifiable(_weeklyCalories);
  List<int> _weeklyFloors = List.filled(7, 0);
  List<int> get weeklyFloors => List.unmodifiable(_weeklyFloors);

  int? _currentHeartRate;
  int? get currentHeartRate => _currentHeartRate;
  DateTime? _lastHeartRateMeasuredAt;
  DateTime? get lastHeartRateMeasuredAt => _lastHeartRateMeasuredAt;
  int? _restingHeartRate;
  int? get restingHeartRate => _restingHeartRate;
  int? _todayHeartRateMin;
  int? get todayHeartRateMin => _todayHeartRateMin;
  int? _todayHeartRateMax;
  int? get todayHeartRateMax => _todayHeartRateMax;
  List<int?> _weeklyHeartRate = List.filled(7, null);
  List<int?> get weeklyHeartRate => List.unmodifiable(_weeklyHeartRate);

  static const _dailyTypes = <HealthDataType>[
    HealthDataType.STEPS,
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.EXERCISE_TIME,
    HealthDataType.DISTANCE_WALKING_RUNNING,
    HealthDataType.FLIGHTS_CLIMBED,
    HealthDataType.BODY_TEMPERATURE,
  ];

  static const _sleepTypes = <HealthDataType>[
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_AWAKE,
  ];

  static const _readTypes = <HealthDataType>[
    ..._dailyTypes,
    ..._sleepTypes,
    HealthDataType.RESPIRATORY_RATE,
    HealthDataType.WORKOUT,
  ];

  void setHealthPermissionGranted(bool value) {
    _healthPermissionGranted = value;
    notifyListeners();
  }

  void setManualEntriesEnabled(bool value) {
    _editLocal((state) => state.copyWith(manualEntriesEnabled: value));
  }

  Future<bool> connectAppleHealth() async {
    if (_isSyncing || isDisposed) return false;
    if (!supportsAppleHealth) {
      _syncError = 'Apple Health is available only on iPhone.';
      notifyListeners();
      return false;
    }

    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      await _health.configure();
      final requested = await _health.requestAuthorization(_readTypes);
      _healthPermissionGranted = requested;
      if (!requested) {
        _syncError = 'Health access was not granted.';
        return false;
      }
      final hasData = await _syncFromAppleHealth(notify: false);
      if (isDisposed) return false;
      _appleHealthConnected = hasData;
      await _saveAppleHealthConnection(hasData);
      return hasData;
    } catch (error, stackTrace) {
      if (isDisposed) return false;
      debugPrint('Apple Health connection failed: $error\n$stackTrace');
      _appleHealthConnected = false;
      await _saveAppleHealthConnection(false);
      _syncError = _healthErrorMessage(error);
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> refreshAppleHealth() async {
    if (isDisposed ||
        _isSyncing ||
        !supportsAppleHealth ||
        !_appleHealthConnected) {
      return;
    }
    _isSyncing = true;
    _syncError = null;
    notifyListeners();
    try {
      final hasData = await _syncFromAppleHealth(notify: false);
      if (isDisposed) return;
      _appleHealthConnected = hasData;
      await _saveAppleHealthConnection(hasData);
    } catch (error, stackTrace) {
      debugPrint('Apple Health refresh failed: $error\n$stackTrace');
      _syncError = _healthErrorMessage(error);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> _syncFromAppleHealth({required bool notify}) async {
    final now = _now().toLocal();
    final dayStart = DateTime(now.year, now.month, now.day);
    final overnightStart = dayStart.subtract(const Duration(hours: 12));
    final workoutsStart = now.subtract(const Duration(days: 30));

    final daily = await _health.getHealthDataFromTypes(
      types: _dailyTypes,
      startTime: dayStart,
      endTime: now,
      preferredUnits: const {
        HealthDataType.ACTIVE_ENERGY_BURNED: HealthDataUnit.KILOCALORIE,
        HealthDataType.EXERCISE_TIME: HealthDataUnit.MINUTE,
        HealthDataType.DISTANCE_WALKING_RUNNING: HealthDataUnit.METER,
        HealthDataType.BODY_TEMPERATURE: HealthDataUnit.DEGREE_CELSIUS,
      },
    );
    final sleep = await _health.getHealthDataFromTypes(
      types: _sleepTypes,
      startTime: overnightStart,
      endTime: now,
    );
    final workouts = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.WORKOUT],
      startTime: workoutsStart,
      endTime: now,
    );
    final weekStart = DateTime(dayStart.year, dayStart.month, dayStart.day - 6);
    final weeklyEnergy = await _health.getHealthDataFromTypes(
      types: const [
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.FLIGHTS_CLIMBED,
      ],
      startTime: weekStart,
      endTime: now,
      preferredUnits: const {
        HealthDataType.ACTIVE_ENERGY_BURNED: HealthDataUnit.KILOCALORIE,
      },
    );
    final weeklyHeartRate = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.HEART_RATE],
      startTime: weekStart,
      endTime: now,
      preferredUnits: const {
        HealthDataType.HEART_RATE: HealthDataUnit.BEATS_PER_MINUTE,
      },
    );
    final breathing = await _health.getHealthDataFromTypes(
      types: const [HealthDataType.RESPIRATORY_RATE],
      startTime: overnightStart,
      endTime: now,
    ).catchError((Object error) {
      debugPrint('Respiratory rate unavailable: ${error.runtimeType}');
      return <HealthDataPoint>[];
    });
    final weeklySleepPoints = await _health.getHealthDataFromTypes(
      types: _sleepTypes,
      startTime: dayStart.subtract(const Duration(days: 7, hours: 12)),
      endTime: now,
    );

    final stepHistory = await _stepHistoryReader.read(now);
    if (isDisposed) return false;
    if (!sameHealthDay(now, _now())) {
      refreshDay();
      return _appleHealthConnected;
    }
    final temperature = _latestNumeric(daily, HealthDataType.BODY_TEMPERATURE);
    _applyPulse(daily, weeklyHeartRate, dayStart);
    final dates = stepHistory.dates;
    final previousCounts = _stepCounts;
    _stepCounts = {
      for (var i = 0; i < dates.length; i++)
        if (stepHistory.counts[i] != null)
          dates[i]: stepHistory.counts[i]!
        else if (stepHistory.failedDates.contains(dates[i]) &&
            previousCounts[dates[i]] != null)
          dates[i]: previousCounts[dates[i]]!
    };
    final todaySteps = _stepCounts[dayStart];
    if (!stepHistory.failedDates.contains(dayStart)) {
      _hasStepMeasurementToday = todaySteps != null;
    }
    _stepHistoryError = stepHistory.hasErrors
        ? 'Some step data could not be refreshed. Previous readings are kept where available.'
        : null;
    _data = _data.copyWith(
      steps: todaySteps ?? (_hasStepMeasurementToday ? _data.steps : 0),
      calories: _sum(daily, HealthDataType.ACTIVE_ENERGY_BURNED).round(),
      activeMinutes: _sum(daily, HealthDataType.EXERCISE_TIME).round() +
          _manualWorkoutMinutes,
      distanceKm: _sum(daily, HealthDataType.DISTANCE_WALKING_RUNNING) / 1000,
      floors: _sum(daily, HealthDataType.FLIGHTS_CLIMBED).round(),
      heartRate: _currentHeartRate ?? 0,
      temperature: temperature ?? 0,
    );
    _sleepSummary = _buildSleepSummary(sleep);
    _sleepStages = _buildSleepStages(sleep);
    _collectNightRates(weeklyHeartRate.followedBy(breathing));
    _weeklySleep =
        _buildWeeklySleep(sleepByWakeDay(weeklySleepPoints), dayStart);
    _appleHealthWorkouts = _buildWorkouts(workouts);
    _nativeWorkoutSamples = [...weeklyEnergy, ...weeklyHeartRate];
    _nativeStepSamples =
        daily.where((point) => point.type == HealthDataType.STEPS).toList();
    _weeklyCalories = List.generate(7, (index) {
      final date =
          DateTime(weekStart.year, weekStart.month, weekStart.day + index);
      return weeklyEnergy
          .where((point) =>
              point.type == HealthDataType.ACTIVE_ENERGY_BURNED &&
              point.dateTo.year == date.year &&
              point.dateTo.month == date.month &&
              point.dateTo.day == date.day)
          .fold<double>(0, (sum, point) => sum + _numericValue(point))
          .round();
    });
    _weeklyFloors = List.generate(7, (index) {
      final date =
          DateTime(weekStart.year, weekStart.month, weekStart.day + index);
      return weeklyEnergy
          .where((point) =>
              point.type == HealthDataType.FLIGHTS_CLIMBED &&
              point.dateTo.year == date.year &&
              point.dateTo.month == date.month &&
              point.dateTo.day == date.day)
          .fold<double>(0, (sum, point) => sum + _numericValue(point))
          .round();
    });
    _lastSyncedAt = now;
    final hasImportedData = daily.isNotEmpty ||
        sleep.isNotEmpty ||
        workouts.isNotEmpty ||
        weeklyEnergy.isNotEmpty ||
        weeklyHeartRate.isNotEmpty ||
        weeklySleepPoints.isNotEmpty ||
        stepHistory.counts.any((count) => count != null);
    _syncError = hasImportedData
        ? null
        : 'Apple Health returned no data. Open Health, then allow Purr & Pace to read your data in Apps and Services.';
    if (!_hasStepMeasurementToday && _data.floors == 0) {
      final pedometer = await NativeDeviceChannel.pedometerToday();
      if (!isDisposed && sameHealthDay(now, _now()) && pedometer != null) {
        _hasStepMeasurementToday = true;
        _stepCounts[dayStart] = pedometer.steps;
        _data = _data.copyWith(
          steps: pedometer.steps,
          floors: pedometer.floorsAscended,
          distanceKm: pedometer.distanceMeters / 1000,
        );
      }
    }
    if (notify) notifyListeners();
    return hasImportedData;
  }

  void _applyPulse(List<HealthDataPoint> daily,
      List<HealthDataPoint> weeklyHeartRate, DateTime today) {
    final heartRatePoints = daily
        .where((point) => point.type == HealthDataType.HEART_RATE)
        .toList()
      ..sort((first, second) => second.dateTo.compareTo(first.dateTo));
    final heartRateValues = heartRatePoints.map(_numericValue).toList();
    final latestHeartRatePoints = [...heartRatePoints, ...weeklyHeartRate]
      ..sort((first, second) => second.dateTo.compareTo(first.dateTo));
    final latestHeartRate =
        latestHeartRatePoints.isEmpty ? null : latestHeartRatePoints.first;
    _currentHeartRate =
        latestHeartRate == null ? null : _numericValue(latestHeartRate).round();
    _lastHeartRateMeasuredAt = latestHeartRate?.dateTo;
    _restingHeartRate =
        _latestNumeric(daily, HealthDataType.RESTING_HEART_RATE)?.round();
    _todayHeartRateMin = heartRateValues.isEmpty
        ? null
        : heartRateValues
            .reduce((first, second) => first < second ? first : second)
            .round();
    _todayHeartRateMax = heartRateValues.isEmpty
        ? null
        : heartRateValues
            .reduce((first, second) => first > second ? first : second)
            .round();
    _weeklyHeartRate = List.generate(7, (index) {
      final date = DateTime(today.year, today.month, today.day - 6 + index);
      final values = weeklyHeartRate
          .where((point) =>
              point.dateTo.year == date.year &&
              point.dateTo.month == date.month &&
              point.dateTo.day == date.day)
          .map(_numericValue)
          .toList();
      if (values.isEmpty) return null;
      return (values.reduce((sum, value) => sum + value) / values.length)
          .round();
    });
  }

  static const _importKey = 'apple_health_import_v1';
  List<HealthDataPoint> _importedAppleHealth = const [];
  DateTime? _lastAppleHealthImport;
  DateTime? get lastAppleHealthImport => _lastAppleHealthImport;
  bool get canImportAppleHealth =>
      !_isVisualisation && kIsWeb && !_isRestoringAppleHealth && !_isSyncing;

  Future<void> importAppleHealthFile(Uint8List bytes) async {
    if (!canImportAppleHealth || isDisposed) return;
    _isSyncing = true;
    notifyListeners();
    try {
      final now = _now();
      final points =
          await compute((data) => parseAppleHealthExport(data, now), bytes);
      if (isDisposed) return;
      await _store.writeString(
          _importKey,
          jsonEncode({
            'importedAt': now.toIso8601String(),
            'records': points,
          }));
      if (isDisposed) return;
      _importedAppleHealth = points;
      _healthSyncPoints = const [];
      _lastAppleHealthImport = now;
      _syncError = null;
      _healthySyncRevision++;
      refreshDay(notify: false);
      _applyAppleHealthImport();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  List<HealthDataPoint> _healthSyncPoints = const [];
  bool _isRefreshingHealthySync = false;
  bool get isRefreshingHealthySync => _isRefreshingHealthySync;
  DateTime? _lastHealthySync;
  DateTime? get lastHealthySync => _lastHealthySync;
  bool _healthySyncConnected = false;
  bool get healthySyncConnected => _healthySyncConnected;

  Future<void> _restoreWebHealth() async {
    unawaited(refreshHealthySync());
    await _restoreAppleHealthImport();
  }

  Future<String> createHealthySyncToken() async {
    final userId = _store.userId;
    if (userId == null) {
      throw StateError('Sign in before connecting HealthySync.');
    }
    final response = await healthSyncRequest('PUT', userId);
    if (!isDisposed) {
      _healthySyncRevision++;
      _healthySyncConnected = true;
      notifyListeners();
    }
    return response['uploadToken'] as String;
  }

  Future<void> disconnectHealthySync() async {
    await healthSyncRequest('DELETE', _store.userId!);
    if (isDisposed) return;
    _healthySyncRevision++;
    _healthySyncConnected = false;
    _lastHealthySync = null;
    _healthSyncPoints = const [];
    _applyAppleHealthImport();
    notifyListeners();
  }

  int _healthySyncRevision = 0;

  Future<void> refreshHealthySync({bool reportErrors = false}) async {
    final userId = _store.userId;
    if (!kIsWeb || userId == null || isDisposed || _isRefreshingHealthySync) {
      return;
    }
    final revision = _healthySyncRevision;
    _isRefreshingHealthySync = true;
    try {
      final response = await healthSyncRequest('GET', userId);
      if (isDisposed || revision != _healthySyncRevision) return;
      final points = healthSyncPoints(response['records'] as List);
      final syncedAt = response['syncedAt'] as int?;
      final hadPoints = _healthSyncPoints.isNotEmpty;
      _healthSyncPoints = points;
      _healthySyncConnected = response['connected'] == true;
      _lastHealthySync = syncedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(syncedAt);
      if (hadPoints || points.isNotEmpty) {
        refreshDay(notify: false);
        _applyAppleHealthImport();
      }
    } catch (_) {
      if (reportErrors) rethrow;
    } finally {
      _isRefreshingHealthySync = false;
      notifyListeners();
    }
  }

  Future<void> _restoreAppleHealthImport() async {
    final stored = await _store.readString(_importKey);
    if (stored == null || isDisposed) return;
    final snapshot = jsonDecode(stored) as Map<String, dynamic>;
    final points = (snapshot['records'] as List)
        .map((record) =>
            HealthDataPoint.fromJson(record as Map<String, dynamic>))
        .toList();
    _lastAppleHealthImport = DateTime.parse(snapshot['importedAt'] as String);
    _importedAppleHealth = points;
    refreshDay(notify: false);
    _applyAppleHealthImport();
  }

  int _manualWorkoutMinutes = 0;

  void _applyAppleHealthImport() {
    final dates = recentMetricDates(_day);
    final today = dates.last;
    final points =
        _healthSyncPoints.isEmpty ? _importedAppleHealth : _healthSyncPoints;
    final activity = summarizeImportedActivity(points, _day);
    _stepCounts = activity.stepCounts;
    final pulse = points
        .where((point) =>
            point.type == HealthDataType.HEART_RATE &&
            !point.dateTo.isBefore(dates.first))
        .toList();
    final daily =
        points.where((point) => sameHealthDay(point.dateTo, today)).toList();
    _applyPulse(daily, pulse, today);
    final todaySteps = _stepCounts[today];
    _hasStepMeasurementToday = todaySteps != null;
    _weeklyCalories = activity.weeklyCalories;
    _weeklyFloors = activity.weeklyFloors;
    _data = _data.copyWith(
      steps: todaySteps ?? 0,
      heartRate: _currentHeartRate ?? 0,
      calories: _weeklyCalories.last,
      floors: _weeklyFloors.last,
      distanceKm: activity.distanceKm,
      activeMinutes: activity.exerciseMinutes + _manualWorkoutMinutes,
      activeDaysThisWeek: activity.activeDays,
      streakDays: activity.streakDays,
    );

    final nights = sleepByWakeDay(
        points.where((point) => _sleepTypes.contains(point.type)));
    final sleep = <DateTime, List<HealthDataPoint>>{};
    for (final day in dates) {
      final sources = <String, List<HealthDataPoint>>{};
      for (final point in nights[day] ?? const <HealthDataPoint>[]) {
        sources.putIfAbsent(point.sourceId, () => []).add(point);
      }
      var longest = Duration.zero;
      List<HealthDataPoint> best = const [];
      for (final source in sources.values) {
        final asleep = _buildSleepSummary(source).asleep;
        if (asleep > longest) {
          longest = asleep;
          best = source;
        }
      }
      sleep[day] = best;
    }
    final lastNight = sleep[today] ?? const <HealthDataPoint>[];
    _sleepSummary = _buildSleepSummary(lastNight);
    _sleepStages = _buildSleepStages(lastNight);
    _collectNightRates(points);
    if (_healthSyncPoints.isNotEmpty &&
        _importedAppleHealth.isNotEmpty &&
        !_nightRates.any((rate) => rate.breathing)) {
      final importedRates = _importedAppleHealth
          .where((point) => point.type == HealthDataType.RESPIRATORY_RATE);
      if (importedRates.isNotEmpty) {
        _collectNightRates(points.followedBy(importedRates));
      }
    }
    _weeklySleep = _buildWeeklySleep(sleep, today);
  }

  Future<void> _restoreAppleHealthConnection() async {
    if (!supportsAppleHealth) return;
    final connected = await _store.readBool(_appleHealthConnectedKey);
    if (isDisposed || _isSyncing || connected != true) {
      return;
    }

    _isSyncing = true;
    notifyListeners();
    try {
      await _health.configure();
      final hasData = await _syncFromAppleHealth(notify: false);
      if (isDisposed) return;
      _appleHealthConnected = hasData;
      await _saveAppleHealthConnection(hasData);
    } catch (error, stackTrace) {
      if (isDisposed) return;
      debugPrint('Apple Health restore failed: $error\n$stackTrace');
      _syncError = _healthErrorMessage(error);
      _appleHealthConnected = false;
      await _saveAppleHealthConnection(false);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _saveAppleHealthConnection(bool connected) async {
    await _store.writeBool(_appleHealthConnectedKey, connected);
  }

  String _healthErrorMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('authorization') || message.contains('permission')) {
      return 'Apple Health access was denied. Open Health, then allow Purr & Pace to read your data in Apps and Services.';
    }
    return 'Apple Health could not sync. Try again, then check the app permissions in Health.';
  }

  double _sum(List<HealthDataPoint> points, HealthDataType type) => points
      .where((point) => point.type == type)
      .fold<double>(0, (sum, point) => sum + _numericValue(point));

  double? _latestNumeric(List<HealthDataPoint> points, HealthDataType type) {
    final matching = points.where((point) => point.type == type).toList()
      ..sort((a, b) => b.dateTo.compareTo(a.dateTo));
    return matching.isEmpty ? null : _numericValue(matching.first);
  }

  double _numericValue(HealthDataPoint point) =>
      point.value is NumericHealthValue
          ? (point.value as NumericHealthValue).numericValue.toDouble()
          : 0;

  SleepSummary _buildSleepSummary(List<HealthDataPoint> points) {
    Duration durationFor(HealthDataType type) =>
        points.where((point) => point.type == type).fold(Duration.zero,
            (sum, point) => sum + point.dateTo.difference(point.dateFrom));
    final deep = durationFor(HealthDataType.SLEEP_DEEP);
    final rem = durationFor(HealthDataType.SLEEP_REM);
    final light = durationFor(HealthDataType.SLEEP_LIGHT);
    final stagedAsleep = deep + rem + light;
    final asleep = stagedAsleep > Duration.zero
        ? stagedAsleep
        : durationFor(HealthDataType.SLEEP_ASLEEP);
    final sleepPoints = points
        .where((point) => point.type != HealthDataType.SLEEP_AWAKE)
        .toList();
    sleepPoints.sort((a, b) => a.dateFrom.compareTo(b.dateFrom));
    return SleepSummary(
      asleep: asleep,
      deep: deep,
      rem: rem,
      light: light,
      awake: durationFor(HealthDataType.SLEEP_AWAKE),
      bedtime: sleepPoints.isEmpty ? null : sleepPoints.first.dateFrom,
      wakeTime: sleepPoints.isEmpty
          ? null
          : sleepPoints.map((point) => point.dateTo).reduce(
              (first, second) => first.isAfter(second) ? first : second),
    );
  }

  List<SleepStageSegment> _buildSleepStages(List<HealthDataPoint> points) {
    const stages = {
      HealthDataType.SLEEP_AWAKE: SleepStageKind.awake,
      HealthDataType.SLEEP_REM: SleepStageKind.rem,
      HealthDataType.SLEEP_LIGHT: SleepStageKind.light,
      HealthDataType.SLEEP_DEEP: SleepStageKind.deep,
      HealthDataType.SLEEP_ASLEEP: SleepStageKind.light,
    };
    final result = <SleepStageSegment>[];
    final hasDetailedStages = points.any((point) =>
        point.type == HealthDataType.SLEEP_DEEP ||
        point.type == HealthDataType.SLEEP_REM ||
        point.type == HealthDataType.SLEEP_LIGHT);
    for (final point in points) {
      if (point.type == HealthDataType.SLEEP_ASLEEP && hasDetailedStages) {
        continue;
      }
      final stage = stages[point.type];
      if (stage != null && point.dateTo.isAfter(point.dateFrom)) {
        result.add(SleepStageSegment(
          stage: stage,
          start: point.dateFrom,
          end: point.dateTo,
        ));
      }
    }
    result.sort((a, b) => a.start.compareTo(b.start));
    return List.unmodifiable(result);
  }

  List<SleepNightSummary> _buildWeeklySleep(
      Map<DateTime, List<HealthDataPoint>> grouped, DateTime today) {
    final result = <SleepNightSummary>[];
    for (var offset = 6; offset >= 0; offset--) {
      final day = DateTime(today.year, today.month, today.day - offset);
      final summary = _buildSleepSummary(grouped[day] ?? const []);
      if (summary.hasData) {
        result.add(SleepNightSummary(day: day, summary: summary));
      }
    }
    return List.unmodifiable(result);
  }

  List<AppleHealthWorkout> _buildWorkouts(List<HealthDataPoint> points) {
    final result = <AppleHealthWorkout>[];
    for (final point
        in points.where((item) => item.type == HealthDataType.WORKOUT)) {
      final value = point.value;
      if (value is! WorkoutHealthValue) continue;
      final distance = (value.totalDistance ?? 0).toDouble();
      final distanceKm = distance / 1000;
      result.add(AppleHealthWorkout(
        id: point.uuid,
        title: value.workoutActivityType.name.replaceAll('_', ' '),
        startedAt: point.dateFrom,
        duration: point.dateTo.difference(point.dateFrom),
        distanceKm: distanceKm,
        calories: value.totalEnergyBurned ?? 0,
      ));
    }
    result.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return List.unmodifiable(result);
  }

  bool _hydrationRemindersEnabled = true;
  int _hydrationReminderMinutes = 120;

  List<WaterIntakeEntry> get waterHistory => _local.entriesFor(_now());
  List<WaterIntakeEntry> get allWaterHistory => _local.waterEntries;
  bool get hydrationRemindersEnabled => _hydrationRemindersEnabled;
  int get hydrationReminderMinutes => _hydrationReminderMinutes;

  double get stepsProgress {
    refreshDay(notify: false);
    if (_data.stepsGoal <= 0) return 0.0;

    return (_data.steps / _data.stepsGoal).clamp(0.0, 1.0).toDouble();
  }

  double get caloriesProgress {
    refreshDay(notify: false);
    if (_data.caloriesGoal <= 0) return 0.0;

    return (_data.calories / _data.caloriesGoal).clamp(0.0, 1.0).toDouble();
  }

  double get waterProgress {
    refreshDay(notify: false);
    if (_data.waterGoal <= 0) return 0.0;

    return (_data.water / _data.waterGoal).clamp(0.0, 1.0).toDouble();
  }

  int get completedGoals {
    int completed = 0;

    if (stepsProgress >= 1.0) completed++;
    if (caloriesProgress >= 1.0) completed++;
    if (waterProgress >= 1.0) completed++;

    return completed;
  }

  bool get allGoalsCompleted => completedGoals == 3;

  void updateHeartRate(int value) {
    if (value < 0) return;
    _data = _data.copyWith(
      heartRate: value,
    );

    notifyListeners();
  }

  void updateSteps(int value) {
    if (isDisposed || value < 0 || value > maxExactHealthInteger) return;
    refreshDay(notify: false);
    _hasStepMeasurementToday = true;
    _stepCounts[DateTime(_day.year, _day.month, _day.day)] = value;
    _data = _data.copyWith(
      steps: value,
    );

    notifyListeners();
  }

  void updateCalories(int value) {
    if (value < 0) return;
    _data = _data.copyWith(
      calories: value,
    );

    notifyListeners();
  }

  void updateTemperature(double value) {
    if (!value.isFinite || value < 0) return;
    _data = _data.copyWith(
      temperature: value,
    );

    notifyListeners();
  }

  void updateWater(double value) {
    final millilitres = _waterMillilitres(value, allowZero: true);
    if (millilitres == null) return;
    final recordedAt = _now();
    _editLocal((state) => state.copyWith(waterEntries: [
          if (millilitres > 0)
            WaterIntakeEntry(amountMl: millilitres, recordedAt: recordedAt),
          ...state.waterEntries
              .where((entry) => !sameHealthDay(entry.recordedAt, recordedAt)),
        ]));
  }

  int? _waterMillilitres(double litres, {bool allowZero = false}) {
    final millilitres = litres * 1000;
    if (!millilitres.isFinite ||
        millilitres < 0 ||
        millilitres > maxExactHealthInteger) {
      return null;
    }
    final rounded = millilitres.round();
    return rounded == 0 && !allowZero ? null : rounded;
  }

  void addWater(double amount) {
    final millilitres = _waterMillilitres(amount);
    if (millilitres == null) return;
    final recordedAt = _now();
    _editLocal((state) {
      if (state.waterMlFor(recordedAt) > maxExactHealthInteger - millilitres) {
        return state;
      }
      return state.copyWith(waterEntries: [
        WaterIntakeEntry(amountMl: millilitres, recordedAt: recordedAt),
        ...state.waterEntries,
      ]);
    });
  }

  void setHydrationRemindersEnabled(bool value) =>
      _editLocal((state) => state.copyWith(remindersEnabled: value));

  void setHydrationReminderMinutes(int value) {
    if (value <= 0 || value > maxExactHealthInteger) return;
    _editLocal((state) => state.copyWith(reminderMinutes: value));
  }

  void updateDistance(double value) {
    if (!value.isFinite || value < 0) return;
    _data = _data.copyWith(
      distanceKm: value,
    );

    notifyListeners();
  }

  void updateActiveMinutes(int value) {
    if (value < 0) return;
    _manualWorkoutMinutes += value - _data.activeMinutes;
    _data = _data.copyWith(
      activeMinutes: value,
    );

    notifyListeners();
  }

  void updateFloors(int value) {
    if (value < 0) return;
    _data = _data.copyWith(
      floors: value,
    );

    notifyListeners();
  }

  void updateDailyGoals(
      {required int steps,
      required int calories,
      required double waterLitres}) {
    if (steps <= 0 ||
        steps > maxExactHealthInteger ||
        calories <= 0 ||
        calories > maxExactHealthInteger ||
        !waterLitres.isFinite ||
        waterLitres <= 0) {
      return;
    }
    _editLocal((state) => state.copyWith(
        stepsGoal: steps, caloriesGoal: calories, waterGoal: waterLitres));
  }

  void updateStepsGoal(int value) {
    if (value <= 0 || value > maxExactHealthInteger) return;
    _editLocal((state) => state.copyWith(stepsGoal: value));
  }

  void updateCaloriesGoal(int value) {
    if (value <= 0 || value > maxExactHealthInteger) return;
    _editLocal((state) => state.copyWith(caloriesGoal: value));
  }

  void updateWaterGoal(double value) {
    if (!value.isFinite || value <= 0) return;
    _editLocal((state) => state.copyWith(waterGoal: value));
  }

  void resetDailyData() {
    if (isDisposed) return;
    final day = _now().toLocal();
    _stepCounts.remove(DateTime(day.year, day.month, day.day));
    _stepHistoryError = null;
    _clearDailyMeasurements();
    _editLocal((state) => state.copyWith(
        waterEntries: state.waterEntries
            .where((entry) => !sameHealthDay(entry.recordedAt, day))
            .toList()));
  }
}
