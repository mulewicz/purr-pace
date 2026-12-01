import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../providers/calendar_data_provider.dart';
import '../providers/health_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class WorkoutResult {
  const WorkoutResult({required this.duration});

  final Duration duration;
}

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

class WorkoutStartScreen extends StatelessWidget {
  const WorkoutStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      backgroundColor: AppColors.ink,
      bottomNavigationBar: HealthBottomNav(
        dark: true,
        selectedIndex: 1,
        centerIcon: Icons.close_rounded,
        onHome: () => Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.home, (route) => false),
        onProfile: () => Navigator.pushNamed(context, AppRoutes.profile),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 26, 26, 8),
        child: Column(
          children: [
            Row(
              children: [
                const Spacer(),
                const TinyHandle(dark: true),
                const Spacer(),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.tune_rounded, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 54),
            Text(
              'Swipe up to start',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: Colors.white),
            ),
            const Spacer(),
            Container(
              width: 76,
              height: 260,
              decoration: BoxDecoration(
                color: const Color(0xFF24242B),
                borderRadius: BorderRadius.circular(38),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 22),
                  const Icon(Icons.directions_run_rounded,
                      color: Colors.white24),
                  const Spacer(),
                  const Icon(Icons.keyboard_arrow_up_rounded,
                      color: Colors.white12),
                  const Icon(Icons.keyboard_arrow_up_rounded,
                      color: Colors.white24),
                  const Icon(Icons.keyboard_arrow_up_rounded,
                      color: Colors.white38),
                  const Spacer(),
                  InkWell(
                    onTap: () => Navigator.pushReplacementNamed(
                        context, AppRoutes.workoutActive),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                          color: AppColors.yellow, shape: BoxShape.circle),
                      child: const Text('Start',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500)),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
            const SizedBox(height: 34),
            const Text('0',
                style: TextStyle(
                    color: Colors.white, fontSize: 42, letterSpacing: -2)),
            const Text('km',
                style: TextStyle(color: Colors.white38, fontSize: 12)),
            const Spacer(),
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: const Color(0xFF24242B),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_run_rounded, color: Colors.white),
                  SizedBox(width: 22),
                  Icon(Icons.directions_bike_outlined, color: Colors.white38),
                  SizedBox(width: 18),
                  VerticalDivider(
                      color: Colors.white12, indent: 15, endIndent: 15),
                  SizedBox(width: 18),
                  Icon(Icons.add_rounded, color: Colors.white38),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class WorkoutActiveScreen extends StatefulWidget {
  const WorkoutActiveScreen({super.key});

  @override
  State<WorkoutActiveScreen> createState() => _WorkoutActiveScreenState();
}

class _WorkoutActiveScreenState extends State<WorkoutActiveScreen> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  final Stopwatch _stopwatch = Stopwatch();
  bool _paused = false;
  bool _locked = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _stopwatch.start();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_paused) {
        setState(() => _elapsed = _stopwatch.elapsed);
      }
    });
  }

  String get _time {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(_elapsed.inHours)}:${twoDigits(_elapsed.inMinutes.remainder(60))}:${twoDigits(_elapsed.inSeconds.remainder(60))}';
  }

  Future<void> _finishWorkout() async {
    if (_saving) return;
    _elapsed = _stopwatch.elapsed;
    if (_elapsed.inMinutes == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Complete at least one minute to save a workout.')),
      );
      return;
    }
    setState(() => _saving = true);
    _timer?.cancel();
    _stopwatch.stop();
    final durationMinutes = _elapsed.inMinutes;
    try {
      await context.read<CalendarDataProvider>().addWorkout(
            WorkoutCalendarEvent(
              id: 'workout-${DateTime.now().microsecondsSinceEpoch}',
              date: DateTime.now(),
              type: 'Running',
              durationMinutes: durationMinutes,
              distanceKm: 0,
              calories: 0,
              intensity: 'Not recorded',
              notes:
                  'Duration recorded. Connect Apple Health to import route, heart rate and calories.',
            ),
          );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      if (!_paused) _stopwatch.start();
      _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the workout. Try again.')),
      );
      return;
    }
    if (!mounted) return;
    final health = context.read<HealthProvider>();
    health.updateActiveMinutes(health.data.activeMinutes + durationMinutes);
    Navigator.pushReplacementNamed(
      context,
      AppRoutes.workoutComplete,
      arguments: WorkoutResult(duration: _elapsed),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AppPage(
        backgroundColor: AppColors.ink,
        child: Stack(
          children: [
            IgnorePointer(
              ignoring: _locked,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.maybePop(context),
                          icon: const Icon(Icons.keyboard_arrow_down_rounded,
                              color: Colors.white),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                              color: _paused
                                  ? Colors.white12
                                  : AppColors.green.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(_paused ? 'PAUSED' : 'RUNNING',
                              style: TextStyle(
                                  color: _paused
                                      ? Colors.white60
                                      : AppColors.green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: .8)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(_time,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 43,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -2)),
                    const SizedBox(height: 3),
                    const Text('Outdoor run',
                        style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 20),
                    const Expanded(child: _WorkoutAnimationCard()),
                    const SizedBox(height: 19),
                    const Text('—',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1.4)),
                    const SizedBox(height: 13),
                    const _LiveWorkoutStatus(),
                    const SizedBox(height: 25),
                    Row(
                      children: [
                        Expanded(
                          child: _WorkoutActionButton(
                            label: _paused ? 'RESUME' : 'PAUSE',
                            icon: _paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            tint: AppColors.yellow,
                            onTap: _saving
                                ? null
                                : () => setState(() {
                                      _paused = !_paused;
                                      if (_paused) {
                                        _stopwatch.stop();
                                      } else {
                                        _stopwatch.start();
                                      }
                                      _elapsed = _stopwatch.elapsed;
                                    }),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WorkoutActionButton(
                            label: _saving ? 'SAVING' : 'STOP',
                            icon: Icons.stop_rounded,
                            tint: AppColors.red,
                            onTap: _saving ? null : _finishWorkout,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _WorkoutActionButton(
                            label: 'LOCK',
                            icon: Icons.lock_outline_rounded,
                            tint: AppColors.cyan,
                            onTap: () => setState(() => _locked = true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_locked)
              Positioned.fill(
                child: Container(
                  color: const Color(0xF2111116),
                  child: Center(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.yellow,
                          foregroundColor: AppColors.ink,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 22, vertical: 15)),
                      onPressed: () => setState(() => _locked = false),
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Tap to unlock'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutAnimationCard extends StatelessWidget {
  const _WorkoutAnimationCard();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF202027),
          borderRadius: BorderRadius.circular(28),
        ),
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.timer_outlined, color: AppColors.green, size: 15),
                SizedBox(width: 6),
                Text('Duration tracking',
                    style: TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const RadialGradient(
                    radius: .68,
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0, .58, 1],
                  ).createShader(bounds),
                  child: Image.asset(
                    'assets/placeholders/workout.GIF',
                    fit: BoxFit.contain,
                    semanticLabel: 'Animated cat lifting a dumbbell',
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _LiveWorkoutStatus extends StatelessWidget {
  const _LiveWorkoutStatus();

  @override
  Widget build(BuildContext context) => const Text(
        'Connect Apple Health to import route, heart rate and calories.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white54, fontSize: 11),
      );
}

class _WorkoutActionButton extends StatelessWidget {
  const _WorkoutActionButton({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: tint.withValues(alpha: .16),
          foregroundColor: tint,
          elevation: 0,
        ),
        icon: Icon(icon, size: 18),
        label: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
      );
}

class WorkoutCompleteScreen extends StatelessWidget {
  const WorkoutCompleteScreen({super.key});

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours == 0 ? '$minutes:$seconds' : '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final result = ModalRoute.of(context)?.settings.arguments as WorkoutResult?;
    final duration = result?.duration ?? Duration.zero;
    return AppPage(
      backgroundColor: AppColors.ink,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 42, 22, 28),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                  color: Color(0x2848D59B), shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded,
                  color: AppColors.green, size: 38),
            ),
            const SizedBox(height: 18),
            const Text('Workout complete',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text('Your workout was saved to the Sport calendar.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 36),
            Row(
              children: [
                const Expanded(child: _CompleteMetric(value: '—', label: 'km')),
                Expanded(
                    child: _CompleteMetric(
                        value: _formatDuration(duration), label: 'time')),
                const Expanded(
                    child: _CompleteMetric(value: '—', label: 'kcal')),
              ],
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(22)),
              child: const Column(
                children: [
                  _CompleteDetail(label: 'Duration', value: 'Recorded'),
                  Divider(color: Colors.white12, height: 22),
                  _CompleteDetail(
                      label: 'Route & heart rate', value: 'Apple Health'),
                  Divider(color: Colors.white12, height: 22),
                  _CompleteDetail(label: 'Calories', value: 'Apple Health'),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pushNamedAndRemoveUntil(
                    context, AppRoutes.calendar, (_) => false),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.yellow,
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 16)),
                icon: const Icon(Icons.calendar_month_rounded),
                label: const Text('View Sport calendar'),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context, AppRoutes.home, (_) => false),
              child:
                  const Text('Done', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompleteMetric extends StatelessWidget {
  const _CompleteMetric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      );
}

class _CompleteDetail extends StatelessWidget {
  const _CompleteDetail({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(label, style: const TextStyle(color: Colors.white60)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      );
}
