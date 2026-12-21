import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../models/calendar/calendar_models.dart';
import '../../models/workout/workout_tracking.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';

class WorkoutMetric extends StatelessWidget {
  const WorkoutMetric({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          children: [
            Text(value,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: context.appText,
                    fontSize: 24,
                    fontWeight: FontWeight.w700)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      );
}

class WorkoutTrackingDetails extends StatelessWidget {
  const WorkoutTrackingDetails(
      {super.key, required this.workout, required this.health});

  final WorkoutCalendarEvent workout;
  final HealthProvider health;

  @override
  Widget build(BuildContext context) {
    final tracking = workout.tracking;
    if (tracking == null) return const SizedBox.shrink();
    final cycling = workout.type == 'Cycling';
    final outdoors = workout.type != 'Gym';
    final synced = health.workoutMeasurements(
      tracking.startedAt,
      tracking.startedAt.add(Duration(seconds: tracking.totalSeconds)),
    );
    final calories = workout.calories > 0 ? workout.calories : synced.calories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(
              child: WorkoutMetric(
                  label: 'Active time',
                  value: workoutClock(tracking.activeSeconds))),
          Expanded(
              child: WorkoutMetric(
                  label: 'Total time',
                  value: workoutClock(tracking.totalSeconds))),
        ]),
        if (tracking.goalKm != null || tracking.goalMinutes != null)
          Text(
            (tracking.goalKm != null
                    ? workout.distanceKm >= tracking.goalKm!
                    : tracking.activeSeconds >= tracking.goalMinutes! * 60)
                ? 'Goal reached'
                : 'Goal progress · ${tracking.goalKm != null ? '${workout.distanceKm.toStringAsFixed(2)} / ${tracking.goalKm} km' : '${workoutClock(tracking.activeSeconds)} / ${tracking.goalMinutes} min'}',
            textAlign: TextAlign.center,
          ),
        if (outdoors) ...[
          Row(children: [
            Expanded(
                child: WorkoutMetric(
                    label: 'GPS distance',
                    value: tracking.hasGpsDistance
                        ? '${workout.distanceKm.toStringAsFixed(2)} km'
                        : '—')),
            Expanded(
                child: WorkoutMetric(
              label: cycling ? 'Average speed' : 'Average pace',
              value: workoutSpeed(
                  tracking.activeSeconds == 0
                      ? 0
                      : workout.distanceKm * 3600 / tracking.activeSeconds,
                  cycling: cycling),
            )),
          ]),
          if (tracking.route.isNotEmpty)
            WorkoutRoutePreview(points: tracking.route),
          if (tracking.splits.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Kilometre splits',
                style: Theme.of(context).textTheme.titleMedium),
            for (var i = 0; i < tracking.splits.length; i++)
              ListTile(
                  dense: true,
                  title: Text('Km ${i + 1}'),
                  trailing: Text(workoutClock(tracking.splits[i]))),
          ],
        ] else ...[
          Text('${tracking.sets.length} sets', textAlign: TextAlign.center),
          for (final set in tracking.sets)
            ListTile(
                dense: true,
                title: Text(set.name),
                trailing: Text('${set.reps} × ${set.kg} kg')),
        ],
        if (calories != null || synced.averageBpm != null)
          Row(children: [
            if (calories != null)
              Expanded(
                  child: WorkoutMetric(
                      label: 'Active energy', value: '$calories kcal')),
            if (synced.averageBpm case final bpm?)
              Expanded(
                  child: WorkoutMetric(
                      label: 'Average heart rate', value: '$bpm bpm')),
          ]),
      ],
    );
  }
}

class WorkoutRoutePreview extends StatelessWidget {
  const WorkoutRoutePreview({super.key, required this.points});
  final List<WorkoutPoint> points;

  @override
  Widget build(BuildContext context) => Container(
        height: 170,
        decoration: BoxDecoration(
          color: const Color(0xFFF2EDF5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: points.isEmpty
            ? const Center(
                child: Text('Waiting for GPS points',
                    style: TextStyle(color: AppColors.ink)))
            : CustomPaint(
                painter: _RoutePainter(points, points.length),
                child: const SizedBox.expand()),
      );
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.points, this.pointCount);
  final List<WorkoutPoint> points;
  final int pointCount;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 18.0;
    final origin = points.first;
    final latScale = math.cos(origin.lat * math.pi / 180).abs();
    final projected = points
        .map((point) => Offset(
              ((point.lng - origin.lng + 540) % 360 - 180) * latScale,
              origin.lat - point.lat,
            ))
        .toList();
    var left = 0.0, right = 0.0, top = 0.0, bottom = 0.0;
    for (final p in projected) {
      left = math.min(left, p.dx);
      right = math.max(right, p.dx);
      top = math.min(top, p.dy);
      bottom = math.max(bottom, p.dy);
    }
    final scale = math.min(
        (size.width - 2 * inset) / math.max(right - left, .000001),
        (size.height - 2 * inset) / math.max(bottom - top, .000001));
    final center = Offset((left + right) / 2, (top + bottom) / 2);
    final path = Path();
    Offset project(int index) =>
        size.center(Offset.zero) + (projected[index] - center) * scale;
    for (var i = 0; i < points.length; i++) {
      final p = project(i);
      if (i == 0 || points[i].startsSegment) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    final paint = Paint()..color = const Color(0xFF704369);
    canvas.drawPath(
        path,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(project(0), 4, paint);
    canvas.drawCircle(
        project(points.length - 1), 5, paint..color = AppColors.ink);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.pointCount != pointCount;
}
