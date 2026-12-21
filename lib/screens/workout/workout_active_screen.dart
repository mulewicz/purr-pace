part of 'workout_screens.dart';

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
  final _tracker = WorkoutGpsTracker();
  final _sets = <WorkoutSet>[];
  late final Timer _ticker;
  StreamSubscription<Position>? _gps;
  _WorkoutPlan? _plan;
  Duration? _restUntil;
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
      await allowWorkoutLocation();
      if (!mounted) return;
      _gps = Geolocator.getPositionStream(locationSettings: workoutGpsSettings)
          .listen(
        _onPosition,
        onError: (Object _) {
          if (!mounted) return;
          setState(_tracker.markUnavailable);
        },
      );
    } catch (_) {
      if (mounted) setState(_tracker.markUnavailable);
    }
  }

  void _onPosition(Position point) {
    if (!mounted || !_active.isRunning || _saving) return;
    final previousSplitCount = _tracker.splitCount;
    if (!_tracker.addPosition(
      point,
      now: DateTime.now(),
      seconds: _active.elapsedMilliseconds / 1000,
    )) {
      return;
    }

    setState(() {
      if (_tracker.splitCount > previousSplitCount) {
        _splitNotice = true;
        _splitTimer?.cancel();
        _splitTimer = Timer(const Duration(seconds: 6), () {
          if (mounted) setState(() => _splitNotice = false);
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _tracker.resetSegment();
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
      distanceKm: _tracker.meters / 1000,
      calories: calories ?? 0,
      intensity: 'Not recorded',
      notes: '',
      tracking: WorkoutTracking(
        startedAt: _startedAt,
        activeSeconds: activeSeconds,
        totalSeconds: _total.elapsed.inSeconds,
        route: List.unmodifiable(_tracker.route),
        splits: List.unmodifiable(_tracker.splits),
        sets: List.unmodifiable(_sets),
        goalKm: _plan!.km,
        goalMinutes: _plan!.minutes,
        hasGpsDistance: _tracker.meters > 0,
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
        _tracker.resetSegment(clearSpeed: false);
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
        ? _tracker.meters / (plan.km! * 1000)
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
                              ? _tracker.status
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
                                value: _tracker.meters > 0
                                    ? '${(_tracker.meters / 1000).toStringAsFixed(2)} km'
                                    : '—')),
                        Expanded(
                            child: WorkoutMetric(
                          label: cycling ? 'Current speed' : 'Current pace',
                          value: workoutSpeed(_tracker.speedAt(seconds),
                              cycling: cycling),
                        )),
                      ]),
                      WorkoutMetric(
                        label: cycling ? 'Average speed' : 'Average pace',
                        value: workoutSpeed(
                            seconds == 0 ? 0 : _tracker.meters * 3.6 / seconds,
                            cycling: cycling),
                      ),
                      if (_splitNotice)
                        Text(
                            'Kilometre ${_tracker.splitCount} · ${workoutClock(_tracker.lastSplit)}',
                            textAlign: TextAlign.center),
                      TextButton.icon(
                        onPressed: _locked
                            ? null
                            : () => setState(() => _showRoute = !_showRoute),
                        icon: const Icon(Icons.route_outlined),
                        label: Text(_showRoute ? 'Hide route' : 'Show route'),
                      ),
                      if (_showRoute)
                        WorkoutRoutePreview(points: _tracker.route.toList()),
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
                                      _tracker.resetSegment();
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
                if (!_form.currentState!.validate()) {
                  return;
                }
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
