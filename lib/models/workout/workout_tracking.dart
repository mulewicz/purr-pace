typedef WorkoutPoint = ({double lat, double lng, bool startsSegment});
typedef WorkoutSet = ({String name, int reps, double kg});

class WorkoutTracking {
  const WorkoutTracking({
    required this.startedAt,
    required this.activeSeconds,
    required this.totalSeconds,
    this.route = const [],
    this.splits = const [],
    this.sets = const [],
    this.goalKm,
    this.goalMinutes,
    this.hasGpsDistance = false,
  });

  final DateTime startedAt;
  final int activeSeconds;
  final int totalSeconds;
  final List<WorkoutPoint> route;
  final List<int> splits;
  final List<WorkoutSet> sets;
  final double? goalKm;
  final int? goalMinutes;
  final bool hasGpsDistance;

  Map<String, dynamic> toJson() => {
        'startedAt': startedAt.toIso8601String(),
        'activeSeconds': activeSeconds,
        'totalSeconds': totalSeconds,
        'route': [
          for (final p in route) [p.lat, p.lng, p.startsSegment],
        ],
        'splits': splits,
        'sets': [
          for (final set in sets) [set.name, set.reps, set.kg],
        ],
        'goalKm': goalKm,
        'goalMinutes': goalMinutes,
        'hasGpsDistance': hasGpsDistance,
      };

  factory WorkoutTracking.fromJson(Map<String, dynamic> json) =>
      WorkoutTracking(
        startedAt: DateTime.parse(json['startedAt'] as String),
        activeSeconds: json['activeSeconds'] as int,
        totalSeconds: json['totalSeconds'] as int,
        route: [
          for (final point in json['route'] as List)
            (
              lat: (point[0] as num).toDouble(),
              lng: (point[1] as num).toDouble(),
              startsSegment: point[2] as bool,
            ),
        ],
        splits: List<int>.from(json['splits'] as List),
        sets: [
          for (final set in json['sets'] as List)
            (
              name: set[0] as String,
              reps: set[1] as int,
              kg: (set[2] as num).toDouble(),
            ),
        ],
        goalKm: (json['goalKm'] as num?)?.toDouble(),
        goalMinutes: json['goalMinutes'] as int?,
        hasGpsDistance: json['hasGpsDistance'] as bool,
      );
}

String workoutClock(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds ~/ 60 % 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$minutes:$remainder' : '$minutes:$remainder';
}

String workoutSpeed(double kmPerHour, {required bool cycling}) {
  if (!kmPerHour.isFinite || kmPerHour <= 0) return '—';
  if (cycling) return '${kmPerHour.toStringAsFixed(1)} km/h';
  return '${workoutClock((3600 / kmPerHour).round())} /km';
}
