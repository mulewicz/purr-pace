import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import 'calendar_empty_day.dart';
import 'calendar_entry_details.dart';

class CalendarSportDayContent extends StatelessWidget {
  const CalendarSportDayContent(
      {super.key, required this.date, required this.workouts});
  final DateTime date;
  final List<WorkoutCalendarEvent> workouts;

  @override
  Widget build(BuildContext context) {
    final healthProvider = context.watch<HealthProvider>();
    final health = healthProvider.data;
    final appleWorkouts = healthProvider.appleHealthWorkouts
        .where((workout) =>
            workout.startedAt.year == date.year &&
            workout.startedAt.month == date.month &&
            workout.startedAt.day == date.day)
        .toList();
    return Column(
      children: [
        const _StartWorkoutCalendarCard(),
        const SizedBox(height: 10),
        if (workouts.isEmpty && appleWorkouts.isEmpty)
          CalendarEmptyDay(
            icon: Icons.sports_gymnastics_rounded,
            title: 'Your workouts will appear here.',
            subtitle: 'Start your first workout or add a past activity.',
            button: 'Start first workout',
            onTap: () => Navigator.pushNamed(context, AppRoutes.workoutStart),
          ),
        for (final workout in workouts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _WorkoutCard(workout: workout),
          ),
        for (final workout in appleWorkouts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _AppleHealthWorkoutCard(workout: workout),
          ),
        const SizedBox(height: 4),
        _ActivityGoalsCard(health: health),
      ],
    );
  }
}

class _AppleHealthWorkoutCard extends StatelessWidget {
  const _AppleHealthWorkoutCard({required this.workout});

  final AppleHealthWorkout workout;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.green.withValues(alpha: .16),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.apple_rounded, color: AppColors.green),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_workoutTitle(workout.title),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    '${workout.duration.inMinutes} min • Apple Health',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                  if (workout.distanceKm > 0 || workout.calories > 0)
                    Text(
                      '${workout.distanceKm.toStringAsFixed(1)} km • ${workout.calories} kcal',
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                ],
              ),
            ),
            const Icon(Icons.verified_rounded,
                color: AppColors.green, size: 20),
          ],
        ),
      );
}

String _workoutTitle(String value) => value
    .split('_')
    .map((part) => part.isEmpty
        ? part
        : '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}')
    .join(' ');

class _StartWorkoutCalendarCard extends StatelessWidget {
  const _StartWorkoutCalendarCard();

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => Navigator.pushNamed(context, AppRoutes.workoutStart),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                    color: Color(0x2848D59B), shape: BoxShape.circle),
                child: const Icon(Icons.play_arrow_rounded,
                    color: AppColors.green, size: 28),
              ),
              const SizedBox(width: 13),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ready to move?',
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                    SizedBox(height: 3),
                    Text('Start a live workout and save it here automatically.',
                        style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
              const Text('START',
                  style: TextStyle(
                      color: AppColors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
}

class _WorkoutCard extends StatelessWidget {
  const _WorkoutCard({required this.workout});
  final WorkoutCalendarEvent workout;

  @override
  Widget build(BuildContext context) {
    final tracking = workout.tracking;
    final synced = tracking == null
        ? null
        : context
            .watch<HealthProvider>()
            .workoutMeasurements(
              tracking.startedAt,
              tracking.startedAt.add(Duration(seconds: tracking.totalSeconds)),
            )
            .calories;
    final calories = workout.calories > 0 ? workout.calories : synced;
    final details = [
      if (workout.distanceKm > 0) '${workout.distanceKm.toStringAsFixed(1)} km',
      if (calories != null) '$calories kcal',
    ];
    return InkWell(
      onTap: () => showCalendarWorkoutSummary(context, workout),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: context.appCard, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                  color: AppColors.green.withValues(alpha: .16),
                  shape: BoxShape.circle),
              child: Icon(workout.icon, color: AppColors.green),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(workout.type,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                      '${workout.durationMinutes} min • ${workout.intensity} intensity',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 11)),
                  if (details.isNotEmpty)
                    Text(details.join(' • '),
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.arrow_outward_rounded,
                color: AppColors.green, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ActivityGoalsCard extends StatelessWidget {
  const _ActivityGoalsCard({required this.health});
  final dynamic health;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.green.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          _GoalMetric(
              label: 'Steps', value: '${health.steps}/${health.stepsGoal}'),
          _GoalMetric(label: 'Floors', value: '${health.floors}'),
          _GoalMetric(
              label: 'Calories',
              value: '${health.calories}/${health.caloriesGoal}'),
        ],
      ),
    );
  }
}

class _GoalMetric extends StatelessWidget {
  const _GoalMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
            const SizedBox(height: 3),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          ],
        ),
      );
}
