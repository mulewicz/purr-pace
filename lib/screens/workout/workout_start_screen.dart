part of 'workout_screens.dart';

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
      await allowWorkoutLocation();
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
