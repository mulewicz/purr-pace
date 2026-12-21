import 'package:material_ui/material_ui.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/calendar_repository.dart';
import '../../models/calendar/calendar_models.dart';
import '../../models/calendar/calendar_snapshot.dart';
import '../../models/calendar/period_history.dart';

export '../../models/calendar/calendar_models.dart';

import '../shared/lifecycle_change_notifier.dart';

import '../../services/weather/weather_forecast_service.dart';

class CalendarDataProvider extends LifecycleChangeNotifier {
  CalendarDataProvider(
      {WeatherForecastService? weatherForecastService,
      AccountLocalStore? store,
      CalendarRepository? repository})
      : _weatherForecastService =
            weatherForecastService ?? WeatherForecastService(),
        _ownsWeatherService = weatherForecastService == null,
        _repository = repository ??
            CalendarRepository(store: store ?? AccountLocalStore.guest()) {
    ready = _load();
  }

  final WeatherForecastService _weatherForecastService;
  final bool _ownsWeatherService;
  final CalendarRepository _repository;
  Future<void> _pendingSave = Future<void>.value();
  String? _loadError;

  String? get loadError => _loadError;
  final List<WorkCalendarEvent> _workEvents = [];
  final List<WorkoutCalendarEvent> _workouts = [];
  final Map<String, PeriodLog> _periodLogs = {};
  final Map<String, WeatherInsight> _weatherByDate = {};
  DateTime _cycleStart =
      calendarDateOnly(DateTime.now().subtract(const Duration(days: 24)));
  int _cycleLength = 28;
  int _periodLength = 5;
  bool _isLoading = true;
  bool _isWeatherLoading = false;
  String? _weatherError;
  DateTime? _weatherUpdatedAt;

  late Future<void> ready;
  Future<void>? _mutationTail;
  String? _storageError;
  String? get storageError => _storageError;

  List<WorkCalendarEvent> workEventsFor(DateTime date) =>
      _workEvents.where((event) => sameCalendarDay(event.date, date)).toList()
        ..sort((a, b) => a.startMinute.compareTo(b.startMinute));

  List<WorkoutCalendarEvent> workoutsFor(DateTime date) => _workouts
      .where((workout) => sameCalendarDay(workout.date, date))
      .toList();

  PeriodLog? periodLogFor(DateTime date) => _periodLogs[calendarDateKey(date)];
  bool isForecastPeriodDay(DateTime date) =>
      periodHistory.isForecastDay(date, DateTime.now(), _periodLength);

  PeriodHistory _periodHistory = PeriodHistory(const []);
  PeriodHistory get periodHistory => _periodHistory;

  int get cycleLength => _cycleLength;
  int get periodLength => _periodLength;
  DateTime get cycleStart => _cycleStart;
  bool get isLoading => _isLoading;
  bool get isWeatherLoading => _isWeatherLoading;
  String? get weatherError => _weatherError;
  DateTime? get weatherUpdatedAt => _weatherUpdatedAt;
  bool get hasWeatherForecast => _weatherByDate.isNotEmpty;

  int cycleDayFor(DateTime date) {
    final difference = calendarDaysBetween(_cycleStart, date);
    final remainder = difference % _cycleLength;
    return (remainder < 0 ? remainder + _cycleLength : remainder) + 1;
  }

  bool isPredictedPeriodDay(DateTime date) =>
      cycleDayFor(date) <= _periodLength;

  DateTime get expectedPeriodDate {
    final today = calendarDateOnly(DateTime.now());
    if (today.isBefore(_cycleStart)) return _cycleStart;
    final elapsedDays = calendarDaysBetween(_cycleStart, today);
    final completedCycles = elapsedDays < 0 ? 0 : elapsedDays ~/ _cycleLength;
    return DateTime(_cycleStart.year, _cycleStart.month,
        _cycleStart.day + (completedCycles + 1) * _cycleLength);
  }

  WeatherInsight? weatherFor(DateTime date) =>
      _weatherByDate[calendarDateKey(date)];

  Future<void> refreshWeather() async {
    if (_isWeatherLoading || isDisposed) return;
    _isWeatherLoading = true;
    _weatherError = null;
    notifyListeners();
    try {
      final forecast = await _weatherForecastService.fetchLocalForecast();
      if (isDisposed) return;
      _weatherByDate
        ..clear()
        ..addEntries(forecast.map((day) => MapEntry(
              calendarDateKey(day.date),
              _weatherInsightFor(day),
            )));
      _weatherUpdatedAt = DateTime.now();
    } on WeatherForecastException catch (error) {
      _weatherError = error.message;
    } catch (_) {
      _weatherError = 'Could not load weather. Check your internet connection.';
    } finally {
      _isWeatherLoading = false;
      notifyListeners();
    }
  }

  WeatherInsight _weatherInsightFor(WeatherForecastDay day) {
    final rainy = day.precipitation > 45 || day.weatherCode >= 51;
    final windy = day.windKph > 25;
    final good =
        !rainy && !windy && day.temperature >= 10 && day.temperature <= 27;
    final condition = _weatherCondition(day.weatherCode);
    final advice = good
        ? 'Great for a walk, run, or cycle outdoors.'
        : rainy
            ? 'Choose a short walk with rain gear or train indoors.'
            : windy
                ? 'A sheltered walk is a better choice than cycling.'
                : 'A gentle walk is comfortable; dress in layers.';
    return WeatherInsight(
      temperature: day.temperature,
      precipitation: day.precipitation,
      windKph: day.windKph,
      uv: day.uv,
      condition: condition,
      icon: rainy
          ? Icons.umbrella_outlined
          : windy
              ? Icons.air_rounded
              : day.weatherCode <= 1
                  ? Icons.wb_sunny_outlined
                  : Icons.cloud_outlined,
      activityAdvice: advice,
      isGoodForOutdoorActivity: good,
    );
  }

  String _weatherCondition(int code) {
    if (code <= 1) return 'Clear';
    if (code <= 3) return 'Partly cloudy';
    if (code <= 48) return 'Foggy';
    if (code <= 67) return 'Rain showers';
    if (code <= 77) return 'Snow showers';
    if (code <= 82) return 'Heavy showers';
    return 'Thunderstorms';
  }

  Future<void> _load() async {
    _loadError = null;
    _isLoading = true;
    try {
      final saved = await _repository.load();
      if (saved == null || isDisposed) return;
      _applySnapshot(saved);
    } on FormatException {
      _loadError = 'Saved calendar data could not be read.';
    } on TypeError {
      _loadError = 'Saved calendar data has an unsupported format.';
    } catch (_) {
      _loadError = 'Saved calendar data could not be loaded. Try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  CalendarSnapshot get _snapshot => CalendarSnapshot(
        cycleStart: _cycleStart,
        cycleLength: _cycleLength,
        periodLength: _periodLength,
        workEvents: _workEvents,
        workouts: _workouts,
        periodLogs: _periodLogs.values.toList(),
      );

  void _applySnapshot(CalendarSnapshot saved) {
    _cycleStart = saved.cycleStart;
    _cycleLength = saved.cycleLength;
    _periodLength = saved.periodLength;
    _workEvents
      ..clear()
      ..addAll(saved.workEvents);
    _workouts
      ..clear()
      ..addAll(saved.workouts);
    _periodLogs
      ..clear()
      ..addEntries(saved.periodLogs
          .map((log) => MapEntry(calendarDateKey(log.date), log)));
    _periodHistory = PeriodHistory(_periodLogs.values);
  }

  /// Publish a change only after saving it; serialize simultaneous edits so
  /// a failed operation cannot remain in memory or be duplicated on retry.
  Future<void> _mutate(CalendarSnapshot Function(CalendarSnapshot) update) {
    Future<void> run() async {
      await ready;
      if (isDisposed) return;
      if (_loadError != null) {
        throw StateError('Load calendar data before editing.');
      }
      final current = _snapshot;
      final updated = update(current);
      if (identical(updated, current)) return;
      try {
        await _repository.save(updated);
        if (isDisposed) return;
        _applySnapshot(updated);
        _storageError = null;
        notifyListeners();
      } catch (_) {
        if (!isDisposed) {
          _storageError = 'Calendar changes could not be saved. Try again.';
          notifyListeners();
        }
        rethrow;
      }
    }

    final previous = _mutationTail;
    final operation = previous == null ? run() : previous.then((_) => run());
    _pendingSave = operation;
    late final Future<void> handled;
    void done() {
      if (identical(_mutationTail, handled)) _mutationTail = null;
    }

    handled = operation.then<void>((_) => done(),
        onError: (Object _, StackTrace __) => done());
    _mutationTail = handled;
    return operation;
  }

  Future<void> addWorkEvent(WorkCalendarEvent event) => _mutate(
      (state) => state.copyWith(workEvents: [...state.workEvents, event]));
  Future<void> updateWorkEvent(WorkCalendarEvent event) => _mutate((state) {
        if (!state.workEvents.any((item) => item.id == event.id)) return state;
        return state.copyWith(workEvents: [
          for (final item in state.workEvents)
            if (item.id == event.id) event else item,
        ]);
      });
  Future<void> deleteWorkEvent(String id) => _mutate((state) => state.copyWith(
      workEvents: state.workEvents.where((event) => event.id != id).toList()));
  bool hasLongerTrackedWorkout(WorkoutCalendarEvent workout) =>
      _workouts.any((item) =>
          item.id != workout.id &&
          item.type == workout.type &&
          item.tracking?.hasGpsDistance == true &&
          item.distanceKm >= workout.distanceKm);

  bool hasFasterTrackedFiveK(WorkoutCalendarEvent workout) {
    int? firstFive(WorkoutCalendarEvent item) {
      final splits = item.tracking?.splits;
      return splits == null || splits.length < 5
          ? null
          : splits.take(5).reduce((a, b) => a + b);
    }

    final time = firstFive(workout);
    return time != null &&
        _workouts.any((item) =>
            item.id != workout.id &&
            item.type == 'Running' &&
            (firstFive(item) ?? time + 1) <= time);
  }

  Future<void> addWorkout(WorkoutCalendarEvent workout) =>
      _mutate((state) => state.copyWith(workouts: [
            ...state.workouts.where((item) => item.id != workout.id),
            workout,
          ]));
  Future<void> deleteWorkout(String id) => _mutate((state) => state.copyWith(
      workouts: state.workouts.where((workout) => workout.id != id).toList()));
  Future<void> savePeriodLog(PeriodLog log) =>
      _mutate((state) => state.copyWith(periodLogs: [
            ...state.periodLogs
                .where((item) => !sameCalendarDay(item.date, log.date)),
            log,
          ]));
  Future<void> recordPeriodStart(DateTime date) => _mutate((state) {
        final previous = state.periodLogs
            .where((log) => sameCalendarDay(log.date, date))
            .firstOrNull;
        return state.copyWith(periodLogs: [
          ...state.periodLogs.where((log) => !sameCalendarDay(log.date, date)),
          PeriodLog(
            date: calendarDateOnly(date),
            symptoms: previous?.symptoms ?? const [],
            mood: previous?.mood ?? '',
            cramps: previous?.cramps ?? 0,
            flow: previous?.flow ?? 'None',
            energy: previous?.energy ?? 0,
            notes: previous?.notes ?? '',
            startsPeriod: true,
          ),
        ]);
      });

  Future<void> setCycleStart(DateTime value) =>
      _mutate((state) => state.copyWith(cycleStart: value));

  Future<void> retryLoad() async {
    if (isDisposed || _isLoading || _loadError == null) return;
    ready = _load();
    await ready;
  }

  Future<void> flush() async {
    await ready;
    await _pendingSave;
    await _repository.flush();
  }

  @override
  void dispose() {
    if (_ownsWeatherService) _weatherForecastService.dispose();
    super.dispose();
  }
}
