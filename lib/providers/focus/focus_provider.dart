import 'dart:async';

import '../../repositories/account_local_store.dart';
import '../../repositories/focus_repository.dart';
import '../../models/focus/focus_snapshot.dart';

import '../shared/lifecycle_change_notifier.dart';

import '../../models/focus/focus_flora_models.dart';
import '../../models/focus/focus_flora_world.dart';
import '../../services/platform/native_device_channel.dart';

List<FocusCountry> _createEmptyFocusWorld() => createFocusFloraWorld()
    .map(
      (country) => country.copyWith(
        plants: country.plants
            .map(
              (plant) => plant.copyWith(
                discovered: false,
                accumulatedFocusMinutes: 0,
              ),
            )
            .toList(),
      ),
    )
    .toList();

class FocusProvider extends LifecycleChangeNotifier {
  static const sessionLength = Duration(minutes: 25);

  static const minSessionMinutes = 5;
  static const maxSessionMinutes = 120;
  static const sessionStepMinutes = 5;

  Duration _plannedDuration = sessionLength;
  Duration _remaining = sessionLength;
  bool _sessionStarted = false;
  DateTime? _leftAt;
  static const returnGrace = Duration(seconds: 5);
  Timer? _ticker;
  DateTime? _deadline;
  final DateTime Function() _now;
  final FocusRepository _repository;
  bool _restoreFailed = false;
  Future<void> _pendingSave = Future<void>.value();
  String? _storageError;
  String? get storageError => _storageError;

  Future<void> flush() async {
    await ready;
    await _pendingSave;
    if (_restoreFailed) throw StateError('Saved focus data is unavailable.');
    await _repository.flush();
  }

  int _revision = 0;
  bool _isRestoring = true;
  final List<void Function()> _pendingActions = [];
  DateTime? _statisticsDay;
  int _statisticsRevision = -1;
  late Future<void> ready;
  bool _isRunning = false;
  int _todayFocusMinutes = 0;
  int _currentStreak = 0;
  int _sessionsCompleted = 0;
  List<int> _weeklyMinutes = List.filled(7, 0);
  List<FocusCountry> _countries = _createEmptyFocusWorld();
  final List<FocusSession> _focusSessions = [];
  final Set<String> _plantsDiscoveredThisWeekIds = {};
  int _totalFocusMinutes = 0;
  static const _focusAreas = [
    FocusArea(id: 'work', label: 'Work', icon: '💼'),
    FocusArea(id: 'study', label: 'Study', icon: '✦'),
    FocusArea(id: 'reading', label: 'Reading', icon: '◌'),
    FocusArea(id: 'personal', label: 'Personal', icon: '☼'),
  ];
  final Map<String, int> _weeklyMinutesByArea = {
    'work': 0,
    'study': 0,
    'reading': 0,
    'personal': 0,
  };
  final Map<String, int> _weeklySessionsByArea = {
    'work': 0,
    'study': 0,
    'reading': 0,
    'personal': 0,
  };
  String _selectedFocusAreaId = 'work';
  String _weeklySummaryAreaId = 'all';
  final String _currentCountryId = 'japan';
  final String _currentPlantId = 'japan-cherry-blossom';

  FocusProvider(
      {DateTime Function()? now,
      AccountLocalStore? store,
      FocusRepository? repository})
      : _now = now ?? DateTime.now,
        _repository = repository ??
            FocusRepository(store: store ?? AccountLocalStore.guest()) {
    ready = _initialize();
  }

  Future<void> _initialize() async {
    _isRestoring = true;
    try {
      await _restoreFocusSummary();
      _restoreFailed = false;
    } on FormatException {
      // The repository preserves malformed originals before an explicit save.
      _restoreFailed = false;
      _storageError =
          'Saved focus data could not be read. Check your progress and retry.';
    } catch (_) {
      _restoreFailed = true;
      _storageError = 'Saved focus data could not be loaded. Try again.';
    } finally {
      _isRestoring = false;
      if (!_restoreFailed && !isDisposed) {
        final pending = List<void Function()>.of(_pendingActions);
        _pendingActions.clear();
        for (final action in pending) {
          action();
        }
      }
      notifyListeners();
    }
  }

  Future<void> retryStorage() async {
    await ready;
    if (isDisposed) return;
    if (_restoreFailed) {
      ready = _initialize();
      await ready;
    }
    if (_restoreFailed) throw StateError('Saved focus data is unavailable.');
    _scheduleSave();
    await flush();
  }

  Duration get remaining => _remaining;
  Duration get plannedDuration => _plannedDuration;
  bool get canAdjustDuration =>
      !_sessionStarted && !_isRestoring && !_restoreFailed;

  void adjustDuration({required bool increase}) {
    if (isDisposed || !canAdjustDuration) return;
    final step = increase ? sessionStepMinutes : -sessionStepMinutes;
    final minutes = (_plannedDuration.inMinutes + step)
        .clamp(minSessionMinutes, maxSessionMinutes)
        .toInt();
    final duration = Duration(minutes: minutes);
    if (duration == _plannedDuration) return;
    _plannedDuration = duration;
    _remaining = duration;
    notifyListeners();
  }

  bool get isRunning => _isRunning;
  bool get hasActiveSession => _sessionStarted;

  bool leaveFocus() {
    if (!_sessionStarted || _leftAt != null) return false;
    _updateRemaining();
    if (_remaining == Duration.zero) {
      finish();
      return false;
    }
    _leftAt = _now();
    return true;
  }

  Duration? returnToFocus() {
    final leftAt = _leftAt;
    if (leftAt == null) return null;
    final now = _now();
    if (now.difference(leftAt) >= returnGrace) return finish();
    _leftAt = null;
    if (_isRunning) _deadline = now.add(_remaining);
    notifyListeners();
    return null;
  }

  int get todayFocusMinutes {
    _refreshStatistics();
    return _todayFocusMinutes;
  }

  int get currentStreak {
    _refreshStatistics();
    return _currentStreak;
  }

  int get sessionsCompleted => _sessionsCompleted;
  List<int> get weeklyMinutes {
    _refreshStatistics();
    return List.unmodifiable(_weeklyMinutes);
  }

  int get weeklyTotalMinutes =>
      weeklyMinutes.fold(0, (sum, minutes) => sum + minutes);
  int get bestDayMinutes => weeklyMinutes.reduce((a, b) => a > b ? a : b);
  int get completedMinutes => (_plannedDuration - _remaining).inMinutes;

  List<FocusCountry> get countries => List.unmodifiable(_countries);
  List<FocusPlant> get allPlants => List.unmodifiable([
        for (final country in _countries) ...country.plants,
      ]);
  FocusCountry get currentCountry => getCountryById(_currentCountryId)!;
  FocusPlant get currentPlant => getPlantById(_currentPlantId)!;
  List<FocusPlant> get discoveredPlants =>
      List.unmodifiable(allPlants.where((plant) => plant.discovered));
  List<FocusPlant> get plantsDiscoveredThisWeek {
    _refreshStatistics();
    return List.unmodifiable([
      for (final plant in allPlants)
        if (_plantsDiscoveredThisWeekIds.contains(plant.id)) plant,
    ]);
  }

  List<FocusSession> get focusSessions => List.unmodifiable(_focusSessions);
  int get totalFocusMinutes => _totalFocusMinutes;
  int get focusMinutesThisWeek {
    _refreshStatistics();
    return _weeklyMinutesByArea.values.fold(0, (sum, minutes) => sum + minutes);
  }

  int get sessionsThisWeek {
    _refreshStatistics();
    return _weeklySessionsByArea.values
        .fold(0, (sum, sessions) => sum + sessions);
  }

  List<FocusArea> get focusAreas => List.unmodifiable(_focusAreas);
  FocusArea get selectedFocusArea =>
      _focusAreas.firstWhere((area) => area.id == _selectedFocusAreaId);
  String get weeklySummaryAreaId => _weeklySummaryAreaId;
  String get weeklySummaryLabel => _weeklySummaryAreaId == 'all'
      ? 'All focus'
      : _focusAreas.firstWhere((area) => area.id == _weeklySummaryAreaId).label;
  int get weeklySummaryMinutes {
    _refreshStatistics();
    return _weeklySummaryAreaId == 'all'
        ? focusMinutesThisWeek
        : _weeklyMinutesByArea[_weeklySummaryAreaId] ?? 0;
  }

  int get weeklySummarySessions {
    _refreshStatistics();
    return _weeklySummaryAreaId == 'all'
        ? sessionsThisWeek
        : _weeklySessionsByArea[_weeklySummaryAreaId] ?? 0;
  }

  double get currentPlantProgress => currentPlant.progress;
  int get minutesUntilCurrentPlantDiscovery => currentPlant.minutesRemaining;

  FocusCountry? getCountryById(String id) {
    for (final country in _countries) {
      if (country.id == id) return country;
    }
    return null;
  }

  FocusPlant? getPlantById(String id) {
    for (final plant in allPlants) {
      if (plant.id == id) return plant;
    }
    return null;
  }

  List<FocusCountry> countriesForContinent(String continent) =>
      List.unmodifiable(_countries.where(
        (country) => country.continent.toLowerCase() == continent.toLowerCase(),
      ));

  List<FocusPlant> plantsForCountry(String countryId) =>
      List.unmodifiable(getCountryById(countryId)?.plants ?? const []);

  void selectFocusArea(String areaId) {
    if (isDisposed) return;
    if (_isRestoring || _restoreFailed) {
      _pendingActions.add(() => selectFocusArea(areaId));
      return;
    }
    if (!_focusAreas.any((area) => area.id == areaId)) return;
    _revision++;
    _selectedFocusAreaId = areaId;
    notifyListeners();
    _scheduleSave();
  }

  void selectWeeklySummaryArea(String areaId) {
    if (isDisposed) return;
    if (_isRestoring || _restoreFailed) {
      _pendingActions.add(() => selectWeeklySummaryArea(areaId));
      return;
    }
    if (areaId != 'all' && !_focusAreas.any((area) => area.id == areaId)) {
      return;
    }
    _revision++;
    _weeklySummaryAreaId = areaId;
    notifyListeners();
    _scheduleSave();
  }

  void start() {
    if (isDisposed) return;
    if (_isRestoring || _restoreFailed) {
      _pendingActions.add(() => start());
      return;
    }
    if (_isRunning || isDisposed) return;
    _sessionStarted = true;
    _isRunning = true;
    _deadline = _now().add(_remaining);
    unawaited(NativeDeviceChannel.haptic('light'));
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_leftAt != null) return;
      _updateRemaining();
      if (_remaining == Duration.zero) {
        finish();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void _updateRemaining() {
    final deadline = _deadline;
    if (!_isRunning || deadline == null || _leftAt != null) return;
    final remaining = deadline.difference(_now());
    _remaining = remaining < Duration.zero ? Duration.zero : remaining;
  }

  void pause() {
    if (isDisposed) return;
    if (_isRestoring || _restoreFailed) {
      _pendingActions.add(() => pause());
      return;
    }
    _updateRemaining();
    _deadline = null;
    _isRunning = false;
    _ticker?.cancel();
    _ticker = null;
    unawaited(NativeDeviceChannel.haptic('light'));
    notifyListeners();
  }

  Duration? finish() {
    if (isDisposed || !_sessionStarted) return null;
    _updateRemaining();
    final completed = _leftAt == null && _remaining == Duration.zero;
    final elapsed = _plannedDuration - _remaining;
    _leftAt = null;
    _deadline = null;
    _ticker?.cancel();
    _ticker = null;
    _isRunning = false;
    _remaining = _plannedDuration;
    _sessionStarted = false;
    if (completed) {
      addCompletedFocusSession(_plannedDuration.inMinutes);
      unawaited(NativeDeviceChannel.haptic('success'));
      return null;
    }
    notifyListeners();
    return elapsed;
  }

  void addCompletedFocusSession(int minutes) {
    if (isDisposed) return;
    if (_isRestoring || _restoreFailed) {
      _pendingActions.add(() => addCompletedFocusSession(minutes));
      return;
    }
    if (minutes <= 0) return;

    _revision++;
    final plant = currentPlant;
    final updatedMinutes = plant.accumulatedFocusMinutes + minutes;
    final becameDiscovered =
        !plant.discovered && updatedMinutes >= plant.requiredFocusMinutes;
    _replacePlant(
      plant.copyWith(
        accumulatedFocusMinutes: updatedMinutes,
        discovered: plant.discovered || becameDiscovered,
      ),
    );

    _totalFocusMinutes += minutes;
    _todayFocusMinutes += minutes;
    _weeklyMinutes = [..._weeklyMinutes]..[_weeklyMinutes.length - 1] +=
        minutes;
    _sessionsCompleted++;
    _weeklyMinutesByArea.update(
      _selectedFocusAreaId,
      (value) => value + minutes,
      ifAbsent: () => minutes,
    );
    _weeklySessionsByArea.update(
      _selectedFocusAreaId,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    _focusSessions.add(FocusSession(
      id: 'focus-${_now().microsecondsSinceEpoch}',
      startedAt: _now().subtract(Duration(minutes: minutes)),
      durationMinutes: minutes,
      completed: true,
      plantId: plant.id,
      countryId: plant.countryId,
      focusAreaId: _selectedFocusAreaId,
    ));
    if (becameDiscovered) _plantsDiscoveredThisWeekIds.add(plant.id);
    _refreshStatistics();
    notifyListeners();
    _scheduleSave();
  }

  Future<void> _restoreFocusSummary() async {
    final saved = await _repository.load();
    if (isDisposed || saved == null) return;
    if (_focusAreas.any((area) => area.id == saved.selectedArea)) {
      _selectedFocusAreaId = saved.selectedArea;
    }
    if (saved.weeklySummaryArea == 'all' ||
        _focusAreas.any((area) => area.id == saved.weeklySummaryArea)) {
      _weeklySummaryAreaId = saved.weeklySummaryArea;
    }
    _weeklyMinutesByArea
      ..clear()
      ..addAll(saved.minutesByArea);
    _weeklySessionsByArea
      ..clear()
      ..addAll(saved.sessionsByArea);
    _todayFocusMinutes = saved.todayMinutes;
    _currentStreak = saved.currentStreak;
    _sessionsCompleted = saved.sessionsCompleted;
    _totalFocusMinutes = saved.totalMinutes;
    _weeklyMinutes = List.of(saved.weeklyMinutes);
    _plantsDiscoveredThisWeekIds
      ..clear()
      ..addAll(saved.discoveredPlantIds);
    for (final plant in allPlants) {
      final minutes = saved.plantMinutes[plant.id] ?? 0;
      _replacePlant(plant.copyWith(
          accumulatedFocusMinutes: minutes,
          discovered: minutes >= plant.requiredFocusMinutes));
    }
    _focusSessions
      ..clear()
      ..addAll(saved.sessions);
    _revision++;
    _refreshStatistics();
    _storageError = null;
  }

  void _scheduleSave() {
    final save = _saveFocusSummary();
    _pendingSave = save;
    unawaited(save.catchError((Object error) {
      if (isDisposed) return;
      _storageError = 'Focus data could not be saved. Try again.';
      notifyListeners();
    }));
  }

  Future<void> _saveFocusSummary() async {
    final snapshot = FocusSnapshot(
        selectedArea: _selectedFocusAreaId,
        weeklySummaryArea: _weeklySummaryAreaId,
        minutesByArea: _weeklyMinutesByArea,
        sessionsByArea: _weeklySessionsByArea,
        todayMinutes: _todayFocusMinutes,
        currentStreak: _currentStreak,
        sessionsCompleted: _sessionsCompleted,
        totalMinutes: _totalFocusMinutes,
        weeklyMinutes: _weeklyMinutes,
        discoveredPlantIds: _plantsDiscoveredThisWeekIds.toList(),
        plantMinutes: {
          for (final plant in allPlants) plant.id: plant.accumulatedFocusMinutes
        },
        sessions: _focusSessions);
    await _repository.save(snapshot);
    if (_storageError != null) {
      _storageError = null;
      notifyListeners();
    }
  }

  // Derive rolling statistics from dated sessions, rather than retaining
  // yesterday's counters forever. UTC date keys avoid daylight saving offsets.
  void _refreshStatistics() {
    DateTime day(DateTime value) {
      final local = value.toLocal();
      return DateTime.utc(local.year, local.month, local.day);
    }

    final today = day(_now());
    if (_statisticsDay == today && _statisticsRevision == _revision) return;
    _statisticsDay = today;
    _statisticsRevision = _revision;
    _todayFocusMinutes = 0;
    _weeklyMinutes = List.filled(7, 0);
    _weeklyMinutesByArea.updateAll((_, __) => 0);
    _weeklySessionsByArea.updateAll((_, __) => 0);
    final activeDays = <DateTime>{};
    final plantTotals = <String, int>{};
    _plantsDiscoveredThisWeekIds.clear();
    for (final session
        in _focusSessions.where((session) => session.completed)) {
      final completedDay = day(
          session.startedAt.add(Duration(minutes: session.durationMinutes)));
      final age = today.difference(completedDay).inDays;
      activeDays.add(completedDay);
      if (age == 0) _todayFocusMinutes += session.durationMinutes;
      if (age >= 0 && age < 7) {
        _weeklyMinutes[6 - age] += session.durationMinutes;
        _weeklyMinutesByArea.update(
            session.focusAreaId, (v) => v + session.durationMinutes,
            ifAbsent: () => session.durationMinutes);
        _weeklySessionsByArea.update(session.focusAreaId, (v) => v + 1,
            ifAbsent: () => 1);
      }
      final previous = plantTotals[session.plantId] ?? 0;
      final total = previous + session.durationMinutes;
      plantTotals[session.plantId] = total;
      final plant = getPlantById(session.plantId);
      if (plant != null &&
          previous < plant.requiredFocusMinutes &&
          total >= plant.requiredFocusMinutes &&
          age >= 0 &&
          age < 7) {
        _plantsDiscoveredThisWeekIds.add(plant.id);
      }
    }
    _currentStreak = 0;
    var cursor = activeDays.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    while (activeDays.contains(cursor)) {
      _currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
  }

  void _replacePlant(FocusPlant updatedPlant) {
    _countries = [
      for (final country in _countries)
        if (country.id == updatedPlant.countryId)
          country.copyWith(
            plants: [
              for (final plant in country.plants)
                if (plant.id == updatedPlant.id) updatedPlant else plant,
            ],
          )
        else
          country,
    ];
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
