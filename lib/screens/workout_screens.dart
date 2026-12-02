import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../models/workout_tracking.dart';
import '../widgets/workout_tracking_details.dart';
import '../providers/calendar_data_provider.dart';
import '../providers/calendar_settings_provider.dart';
import '../providers/health_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class WorkoutSummaryCarouselCard extends StatelessWidget {
  const WorkoutSummaryCarouselCard({super.key});

  @override
  Widget build(BuildContext context) {
    final calendar = context.watch<CalendarDataProvider>();
    final health = context.watch<HealthProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekDates =
        List.generate(7, (index) => today.subtract(Duration(days: 6 - index)));
    final workouts = [
      for (final day in weekDates) ...calendar.workoutsFor(day),
    ]..sort((a, b) => b.date.compareTo(a.date));
    final appleWorkouts = health.appleHealthWorkouts.where((workout) {
      return !workout.startedAt.isBefore(weekDates.first);
    }).toList();
    final workoutCount = workouts.length + appleWorkouts.length;
    final minutes =
        workouts.fold<int>(0, (sum, item) => sum + item.durationMinutes) +
            appleWorkouts.fold<int>(
                0, (sum, item) => sum + item.duration.inMinutes);
    final calories = workouts.fold<int>(0, (sum, item) => sum + item.calories) +
        appleWorkouts.fold<int>(0, (sum, item) => sum + item.calories);
    final distance =
        workouts.fold<double>(0, (sum, item) => sum + item.distanceKm) +
            appleWorkouts.fold<double>(0, (sum, item) => sum + item.distanceKm);
    final dailyMinutes = [
      for (final day in weekDates)
        calendar
                .workoutsFor(day)
                .fold<int>(0, (sum, workout) => sum + workout.durationMinutes) +
            appleWorkouts
                .where((workout) =>
                    workout.startedAt.year == day.year &&
                    workout.startedAt.month == day.month &&
                    workout.startedAt.day == day.day)
                .fold<int>(
                    0, (sum, workout) => sum + workout.duration.inMinutes),
    ];
    final highestDailyMinutes = dailyMinutes.fold<int>(
        1, (highest, value) => value > highest ? value : highest);
    final workoutsByType = <String, int>{};
    for (final workout in workouts) {
      workoutsByType.update(workout.type, (count) => count + 1,
          ifAbsent: () => 1);
    }
    for (final workout in appleWorkouts) {
      workoutsByType.update(workout.title, (count) => count + 1,
          ifAbsent: () => 1);
    }
    final typeBreakdown = workoutsByType.entries.toList()
      ..sort((first, second) => second.value.compareTo(first.value));
    final latestLocal = workouts.isEmpty ? null : workouts.first;
    final latestApple = appleWorkouts.isEmpty
        ? null
        : (appleWorkouts..sort((a, b) => b.startedAt.compareTo(a.startedAt)))
            .first;
    final latestIsApple = latestApple != null &&
        (latestLocal == null ||
            latestApple.startedAt.isAfter(latestLocal.date));
    final latestTitle = latestIsApple ? latestApple.title : latestLocal?.type;
    final latestDetails = latestIsApple
        ? '${latestApple.duration.inMinutes} min · ${latestApple.calories} kcal · Apple Health'
        : latestLocal == null
            ? null
            : '${latestLocal.durationMinutes} min · ${latestLocal.calories} kcal · ${latestLocal.intensity}';
    final latestIcon = latestIsApple
        ? Icons.favorite_outline_rounded
        : latestLocal?.icon ?? Icons.directions_run_rounded;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DetailTopBar(),
          const SizedBox(height: 22),
          Text('Workouts', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text('Your training, at a glance.',
              style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 18),
          SoftCard(
            padding: const EdgeInsets.all(22),
            borderRadius: 30,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.directions_run_rounded,
                      color: AppColors.green, size: 21),
                  const SizedBox(width: 9),
                  const Text('THIS WEEK',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .9)),
                  const Spacer(),
                  Text('$workoutCount / 3 sessions',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 11)),
                ]),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: (workoutCount / 3).clamp(0.0, 1.0),
                    color: AppColors.green,
                    backgroundColor: AppColors.green.withValues(alpha: .13),
                  ),
                ),
                const SizedBox(height: 19),
                SizedBox(
                  height: 65,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var index = 0; index < weekDates.length; index++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                width: 7,
                                height: dailyMinutes[index] == 0
                                    ? 5
                                    : 10 +
                                        (dailyMinutes[index] /
                                                highestDailyMinutes) *
                                            34,
                                decoration: BoxDecoration(
                                  color: index == weekDates.length - 1
                                      ? AppColors.green
                                      : AppColors.green.withValues(alpha: .28),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                const [
                                  'M',
                                  'T',
                                  'W',
                                  'T',
                                  'F',
                                  'S',
                                  'S'
                                ][weekDates[index].weekday - 1],
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 17),
                Row(children: [
                  Expanded(
                      child: _WorkoutSummaryMetric(
                          value: '$minutes', label: 'minutes')),
                  Container(width: 1, height: 38, color: context.appLine),
                  Expanded(
                      child: _WorkoutSummaryMetric(
                          value: '$calories', label: 'kcal active')),
                  Container(width: 1, height: 38, color: context.appLine),
                  Expanded(
                      child: _WorkoutSummaryMetric(
                          value:
                              distance == 0 ? '—' : distance.toStringAsFixed(1),
                          label: 'km')),
                ]),
                const SizedBox(height: 21),
                Container(height: 1, color: context.appLine),
                const SizedBox(height: 16),
                if (typeBreakdown.isNotEmpty) ...[
                  const Text('TRAINING MIX',
                      style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .8)),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      for (final entry in typeBreakdown.take(3))
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.green.withValues(alpha: .10),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text('${entry.key}  ${entry.value}',
                              style: TextStyle(
                                  color: context.isDarkMode
                                      ? Colors.white
                                      : AppColors.ink,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                if (latestTitle == null)
                  const Text('No workouts logged this week yet.',
                      style: TextStyle(color: AppColors.muted, fontSize: 12))
                else
                  Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.green.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(latestIcon, color: AppColors.green, size: 20),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(latestTitle,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
                        Text(latestDetails!,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 10)),
                      ],
                    )),
                  ]),
                const SizedBox(height: 22),
                PrimaryButton(
                  label: 'START WORKOUT',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.workoutStart),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutSummaryMetric extends StatelessWidget {
  const _WorkoutSummaryMetric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 9)),
      ]);
}

enum _Sport {
  running('Running', Icons.directions_run_rounded),
  cycling('Cycling', Icons.directions_bike_outlined),
  walking('Walking', Icons.directions_walk_rounded),
  gym('Gym', Icons.fitness_center_rounded);

  const _Sport(this.label, this.icon);
  final String label;
  final IconData icon;
  bool get outdoors => this != gym;
}

class _WorkoutPlan {
  const _WorkoutPlan(this.sport, {this.minutes, this.km, this.position});
  final _Sport sport;
  final int? minutes;
  final double? km;
  final Position? position;
}

const _gpsSettings = LocationSettings(accuracy: LocationAccuracy.best);

Future<void> _allowLocation() async {
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw StateError('Location access unavailable');
  }
}

class WorkoutStartScreen extends StatefulWidget {
  const WorkoutStartScreen({super.key});

  @override
  State<WorkoutStartScreen> createState() => _WorkoutStartScreenState();
}

class _WorkoutStartScreenState extends State<WorkoutStartScreen> {
  _Sport _sport = _Sport.running;
  String _goal = 'No goal';
  String _gpsStatus = 'Location permission is needed for GPS tracking.';
  bool _checking = false;
  Position? _position;

  Future<void> _checkGps() async {
    setState(() {
      _checking = true;
      _gpsStatus = 'Looking for GPS…';
    });
    try {
      await _allowLocation();
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      setState(() {
        _position = position;
        _gpsStatus = position.accuracy <= 40
            ? 'GPS ready'
            : 'Weak GPS signal · move to an open area';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _gpsStatus = 'GPS unavailable · you can still start');
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        backgroundColor: Colors.white,
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BackButton(color: AppColors.ink),
            ),
            const Text('Workout', style: _workoutHeading),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sport in _Sport.values)
                  ChoiceChip(
                    avatar: Icon(sport.icon, size: 18),
                    label: Text(sport.label),
                    selected: _sport == sport,
                    onSelected: (_) => setState(() {
                      _sport = sport;
                      if (!sport.outdoors && _goal == '5 km') _goal = 'No goal';
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Goal', style: TextStyle(color: AppColors.ink)),
            Wrap(
              spacing: 8,
              children: [
                for (final goal in [
                  'No goal',
                  '30 min',
                  if (_sport.outdoors) '5 km'
                ])
                  ChoiceChip(
                    label: Text(goal),
                    selected: _goal == goal,
                    onSelected: (_) => setState(() => _goal = goal),
                  ),
              ],
            ),
            if (_sport.outdoors)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_gpsStatus,
                    style: const TextStyle(color: AppColors.ink)),
                trailing: TextButton(
                  onPressed: _checking ? null : _checkGps,
                  child: const Text('Check GPS'),
                ),
              ),
            _WorkoutCat(_sport.name, size: 145),
            FilledButton(
              onPressed: _checking
                  ? null
                  : () => Navigator.pushReplacementNamed(
                        context,
                        AppRoutes.workoutActive,
                        arguments: _WorkoutPlan(
                          _sport,
                          minutes: _goal == '30 min' ? 30 : null,
                          km: _goal == '5 km' ? 5 : null,
                          position: _position,
                        ),
                      ),
              child: const Text('Start workout'),
            ),
          ],
        ),
      );
}

const _workoutHeading = TextStyle(
  color: AppColors.ink,
  fontSize: 30,
  fontWeight: FontWeight.w700,
);

class WorkoutActiveScreen extends StatefulWidget {
  const WorkoutActiveScreen({super.key});

  @override
  State<WorkoutActiveScreen> createState() => _WorkoutActiveScreenState();
}

class _WorkoutActiveScreenState extends State<WorkoutActiveScreen>
    with WidgetsBindingObserver {
  final _active = Stopwatch()..start();
  final _total = Stopwatch()..start();
  final _startedAt = DateTime.now();
  final _route = <WorkoutPoint>[];
  final _splits = <int>[];
  final _sets = <WorkoutSet>[];
  late final Timer _ticker;
  StreamSubscription<Position>? _gps;
  _WorkoutPlan? _plan;
  Position? _previous;
  double _previousSeconds = 0;
  double _meters = 0;
  double _speed = 0;
  Duration? _restUntil;
  String _gpsStatus = 'Looking for GPS…';
  bool _saving = false;
  bool _showRoute = false;
  bool _locked = false;
  bool _splitNotice = false;
  Timer? _splitTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker =
        Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_plan != null) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    _plan = args is _WorkoutPlan ? args : const _WorkoutPlan(_Sport.running);
    if (_plan!.sport.outdoors) {
      final position = _plan!.position;
      if (position != null &&
          DateTime.now().difference(position.timestamp) <
              const Duration(seconds: 10)) {
        _onPosition(position);
      }
      unawaited(_trackLocation());
    }
  }

  Future<void> _trackLocation() async {
    try {
      await _allowLocation();
      if (!mounted) return;
      _gps =
          Geolocator.getPositionStream(locationSettings: _gpsSettings).listen(
        _onPosition,
        onError: (Object _) {
          if (!mounted) return;
          setState(() {
            _previous = null;
            _speed = 0;
            _gpsStatus = 'GPS unavailable';
          });
        },
      );
    } catch (_) {
      if (mounted) setState(() => _gpsStatus = 'GPS unavailable');
    }
  }

  void _onPosition(Position point) {
    if (!mounted || !_active.isRunning || _saving) return;
    if (!point.accuracy.isFinite ||
        point.accuracy > 40 ||
        !point.latitude.isFinite ||
        !point.longitude.isFinite) {
      setState(() {
        _gpsStatus = 'Weak GPS signal';
        _previous = null;
        _speed = 0;
      });
      return;
    }
    if (DateTime.now().difference(point.timestamp) >
        const Duration(seconds: 15)) {
      return;
    }
    final previous = _previous;
    final seconds = _active.elapsedMilliseconds / 1000;
    final segmentSeconds = previous == null
        ? 0.0
        : point.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (previous != null && segmentSeconds <= 0) return;
    final startsSegment = previous == null || segmentSeconds > 45;
    final distance = startsSegment
        ? 0.0
        : Geolocator.distanceBetween(
            previous.latitude,
            previous.longitude,
            point.latitude,
            point.longitude,
          );
    final threshold = math.max(3, point.accuracy * .25);
    if (!startsSegment &&
        (distance < threshold || distance / segmentSeconds > 40)) {
      if (_gpsStatus != 'GPS ready' || seconds - _previousSeconds > 8) {
        setState(() {
          _gpsStatus = 'GPS ready';
          _speed = 0;
        });
      }
      return;
    }
    setState(() {
      _gpsStatus = 'GPS ready';
      final nextMeters = _meters + distance;
      while (nextMeters >= (_splits.length + 1) * 1000) {
        final splitAt = (_splits.length + 1) * 1000;
        final fraction = (splitAt - _meters) / distance;
        final splitTime =
            _previousSeconds + (seconds - _previousSeconds) * fraction;
        _splits.add(
            math.max(1, splitTime.round() - _splits.fold(0, (a, b) => a + b)));
        _splitNotice = true;
        _splitTimer?.cancel();
        _splitTimer = Timer(const Duration(seconds: 6), () {
          if (mounted) setState(() => _splitNotice = false);
        });
      }
      _speed = startsSegment ? 0 : distance / segmentSeconds * 3.6;
      _meters = nextMeters;
      _previous = point;
      _previousSeconds = seconds;
      _route.add((
        lat: point.latitude,
        lng: point.longitude,
        startsSegment: startsSegment
      ));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _previous = null;
      _speed = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.cancel();
    _splitTimer?.cancel();
    unawaited(_gps?.cancel());
    _active.stop();
    _total.stop();
    super.dispose();
  }

  Future<void> _addSet() async {
    final set = await showDialog<WorkoutSet>(
      context: context,
      builder: (_) => _WorkoutSetDialog(previous: _sets.lastOrNull),
    );
    if (!mounted || set == null) return;
    setState(() {
      _sets.add(set);
      _restUntil = _total.elapsed + const Duration(seconds: 60);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_active.elapsed.inSeconds == 0 && _sets.isEmpty) return;
    final wasActive = _active.isRunning;
    _active.stop();
    _total.stop();
    setState(() => _saving = true);
    final activeSeconds = _active.elapsed.inSeconds;
    final health = context.read<HealthProvider>();
    final calories = health
        .workoutMeasurements(
          _startedAt,
          _startedAt.add(_total.elapsed),
        )
        .calories;
    final workout = WorkoutCalendarEvent(
      id: 'workout-${_startedAt.microsecondsSinceEpoch}',
      date: _startedAt,
      type: _plan!.sport.label,
      durationMinutes: math.max(1, (activeSeconds / 60).ceil()),
      distanceKm: _meters / 1000,
      calories: calories ?? 0,
      intensity: 'Not recorded',
      notes: '',
      tracking: WorkoutTracking(
        startedAt: _startedAt,
        activeSeconds: activeSeconds,
        totalSeconds: _total.elapsed.inSeconds,
        route: List.unmodifiable(_route),
        splits: List.unmodifiable(_splits),
        sets: List.unmodifiable(_sets),
        goalKm: _plan!.km,
        goalMinutes: _plan!.minutes,
        hasGpsDistance: _meters > 0,
      ),
    );
    try {
      await context.read<CalendarDataProvider>().addWorkout(workout);
    } catch (_) {
      if (!mounted) return;
      _total.start();
      if (wasActive) _active.start();
      setState(() {
        _saving = false;
        _previous = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
      return;
    }
    if (!mounted) return;
    health.updateActiveMinutes(health.data.activeMinutes + activeSeconds ~/ 60);
    Navigator.pushReplacementNamed(context, AppRoutes.workoutComplete,
        arguments: workout);
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan!;
    final seconds = _active.elapsed.inSeconds;
    final rest = _restUntil;
    final remaining =
        rest == null ? 0 : math.max(0, (rest - _total.elapsed).inSeconds);
    final cycling = plan.sport == _Sport.cycling;
    final goalProgress = plan.km != null
        ? _meters / (plan.km! * 1000)
        : plan.minutes != null
            ? seconds / (plan.minutes! * 60)
            : null;
    return PopScope(
      canPop: false,
      child: AppPage(
        backgroundColor: Colors.white,
        child: Theme(
          data: buildAppTheme(),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child:
                                Text(plan.sport.label, style: _workoutHeading)),
                        _WorkoutCat(
                            _active.isRunning ? plan.sport.name : 'paused',
                            size: 76),
                      ],
                    ),
                    Text(
                      _active.isRunning
                          ? plan.sport.outdoors
                              ? _gpsStatus
                              : 'In progress'
                          : 'Paused',
                      style: const TextStyle(color: AppColors.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    WorkoutMetric(
                        label: 'Active time', value: workoutClock(seconds)),
                    if (goalProgress != null) ...[
                      const SizedBox(height: 14),
                      Text(goalProgress >= 1
                          ? 'Goal reached'
                          : plan.km != null
                              ? 'Goal · ${plan.km!.toStringAsFixed(0)} km'
                              : 'Goal · ${plan.minutes} min'),
                      LinearProgressIndicator(value: goalProgress.clamp(0, 1)),
                    ],
                    if (plan.sport.outdoors) ...[
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                            child: WorkoutMetric(
                                label: 'Distance',
                                value: _meters > 0
                                    ? '${(_meters / 1000).toStringAsFixed(2)} km'
                                    : '—')),
                        Expanded(
                            child: WorkoutMetric(
                          label: cycling ? 'Current speed' : 'Current pace',
                          value: workoutSpeed(
                              seconds - _previousSeconds > 8 ? 0 : _speed,
                              cycling: cycling),
                        )),
                      ]),
                      WorkoutMetric(
                        label: cycling ? 'Average speed' : 'Average pace',
                        value: workoutSpeed(
                            seconds == 0 ? 0 : _meters * 3.6 / seconds,
                            cycling: cycling),
                      ),
                      if (_splitNotice)
                        Text(
                            'Kilometre ${_splits.length} · ${workoutClock(_splits.last)}',
                            textAlign: TextAlign.center),
                      TextButton.icon(
                        onPressed: _locked
                            ? null
                            : () => setState(() => _showRoute = !_showRoute),
                        icon: const Icon(Icons.route_outlined),
                        label: Text(_showRoute ? 'Hide route' : 'Show route'),
                      ),
                      if (_showRoute) WorkoutRoutePreview(points: _route),
                    ] else ...[
                      const SizedBox(height: 14),
                      if (remaining > 0)
                        WorkoutMetric(
                            label: 'Rest', value: workoutClock(remaining)),
                      for (final set in _sets)
                        ListTile(
                            title: Text(set.name),
                            trailing: Text('${set.reps} × ${set.kg} kg')),
                      OutlinedButton.icon(
                        onPressed: _locked || _saving || !_active.isRunning
                            ? null
                            : _addSet,
                        icon: const Icon(Icons.add),
                        label: const Text('Log set'),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                child: _locked
                    ? OutlinedButton.icon(
                        onPressed: () => setState(() => _locked = false),
                        icon: const Icon(Icons.lock_open_outlined),
                        label: const Text('Unlock controls'),
                      )
                    : Wrap(
                        spacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => setState(() {
                                      _previous = null;
                                      _speed = 0;
                                      _active.isRunning
                                          ? _active.stop()
                                          : _active.start();
                                    }),
                            child: Text(_active.isRunning ? 'Pause' : 'Resume'),
                          ),
                          FilledButton(
                            onPressed: _saving ? null : _save,
                            child: Text(_saving ? 'Saving…' : 'Finish'),
                          ),
                          IconButton(
                            tooltip: 'Lock controls',
                            onPressed: _saving
                                ? null
                                : () => setState(() => _locked = true),
                            icon: const Icon(Icons.lock_outline),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutSetDialog extends StatefulWidget {
  const _WorkoutSetDialog({this.previous});
  final WorkoutSet? previous;

  @override
  State<_WorkoutSetDialog> createState() => _WorkoutSetDialogState();
}

class _WorkoutSetDialogState extends State<_WorkoutSetDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.previous?.name);
  late final _reps =
      TextEditingController(text: (widget.previous?.reps ?? 10).toString());
  late final _kg =
      TextEditingController(text: (widget.previous?.kg ?? 0).toString());
  double? get _weight => double.tryParse(_kg.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    _name.dispose();
    _reps.dispose();
    _kg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Log a set'),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Exercise'),
                    validator: (value) =>
                        value!.trim().isEmpty ? 'Enter an exercise' : null),
                TextFormField(
                    controller: _reps,
                    decoration: const InputDecoration(labelText: 'Reps'),
                    keyboardType: TextInputType.number,
                    validator: (value) =>
                        (int.tryParse(value!.trim()) ?? 0) <= 0
                            ? 'Enter at least one rep'
                            : null),
                TextFormField(
                    controller: _kg,
                    decoration: const InputDecoration(labelText: 'Weight (kg)'),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (_) {
                      final weight = _weight;
                      return weight == null || !weight.isFinite || weight < 0
                          ? 'Enter a valid weight'
                          : null;
                    }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () {
                if (!_form.currentState!.validate()) return;
                Navigator.pop<WorkoutSet>(context, (
                  name: _name.text.trim(),
                  reps: int.parse(_reps.text.trim()),
                  kg: _weight!
                ));
              },
              child: const Text('Save set')),
        ],
      );
}

class _WorkoutCat extends StatelessWidget {
  const _WorkoutCat(this.pose, {required this.size});
  final String pose;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        pose == _Sport.walking.name
            ? 'assets/placeholders/cat_steps.png'
            : 'assets/placeholders/workout_cat_$pose.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
}

class WorkoutCompleteScreen extends StatelessWidget {
  const WorkoutCompleteScreen({super.key});

  Future<void> _openSportCalendar(BuildContext context) async {
    final calendars = context.read<CalendarSettingsProvider>();
    try {
      if (!calendars.isEnabled(CalendarKind.sport)) {
        await calendars.setEnabled(CalendarKind.sport, true);
      }
      await calendars.select(CalendarKind.sport);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not switch calendar mode.')),
      );
      return;
    }
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.calendar, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final workout = args is WorkoutCalendarEvent ? args : null;
    final calendar = context.watch<CalendarDataProvider>();
    final health = context.watch<HealthProvider>();
    return AppPage(
      backgroundColor: Colors.white,
      child: Theme(
        data: buildAppTheme(),
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const _WorkoutCat('complete', size: 150),
            const Text('Workout complete',
                textAlign: TextAlign.center, style: _workoutHeading),
            if (workout != null) ...[
              const SizedBox(height: 8),
              Text('${workout.type} · Saved to Sport calendar',
                  textAlign: TextAlign.center),
              const SizedBox(height: 20),
              WorkoutTrackingDetails(workout: workout, health: health),
              if (health.appleHealthConnected || health.healthySyncConnected)
                TextButton.icon(
                  onPressed: health.isSyncing || health.isRefreshingHealthySync
                      ? null
                      : () async {
                          if (health.healthySyncConnected) {
                            await health.refreshHealthySync(reportErrors: true);
                          } else {
                            await health.refreshAppleHealth();
                          }
                        },
                  icon: const Icon(Icons.sync),
                  label: const Text('Refresh health measurements'),
                ),
              if (workout.tracking?.hasGpsDistance == true &&
                  !calendar.hasLongerTrackedWorkout(workout))
                const ListTile(
                  leading: Icon(Icons.emoji_events_outlined),
                  title: Text('Longest recorded distance for this activity'),
                ),
              if (workout.type == 'Running' &&
                  (workout.tracking?.splits.length ?? 0) >= 5 &&
                  !calendar.hasFasterTrackedFiveK(workout))
                const ListTile(
                  leading: Icon(Icons.timer_outlined),
                  title: Text('Fastest recorded first 5 km'),
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _openSportCalendar(context),
              child: const Text('View Sport calendar'),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context, AppRoutes.home, (_) => false),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
