part of 'workout_screens.dart';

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
          const SessionSummaryHeading(
            title: 'Workouts',
            subtitle: 'Your training, at a glance.',
          ),
          SessionSummaryBox(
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
