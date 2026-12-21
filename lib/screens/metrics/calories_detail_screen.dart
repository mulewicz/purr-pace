import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../models/health/metric_history.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';

import '../../widgets/metrics/metric_progress_ring.dart';
import '../../widgets/metrics/metric_stat_divider.dart';

class CaloriesDetailScreen extends StatelessWidget {
  const CaloriesDetailScreen({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final data = health.data;

    return AppPage(
      bottomNavigationBar: embedded
          ? null
          : HealthBottomNav(
              selectedIndex: 1,
              onHome: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.home,
                (route) => false,
              ),
              onCenter: () => Navigator.pushNamed(
                context,
                AppRoutes.healthMetrics,
              ),
              onProfile: () => Navigator.pushNamed(
                context,
                AppRoutes.calendar,
              ),
            ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!embedded) const DetailTopBar(),
            const SizedBox(height: 20),
            const Center(
              child: Text('Active calories today',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
            const SizedBox(height: 12),
            Center(
              child: MetricProgressRing(
                amount: data.calories,
                label: 'kcal burned',
                icon: Icons.local_fire_department_rounded,
                color: AppColors.red,
                goal: data.caloriesGoal,
                progress: health.caloriesProgress,
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '${(data.caloriesGoal - data.calories).clamp(0, data.caloriesGoal)} kcal to today\'s goal',
                style: const TextStyle(
                    color: AppColors.red, fontWeight: FontWeight.w600),
              ),
            ),
            Center(
              child: Image.asset(
                'assets/cat_weight.png',
                width: 140,
                height: 110,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
            const SizedBox(height: 12),
            Text('Daily overview',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Live active-energy data from Apple Health',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            _CaloriesOverviewCard(
              calories: data.calories,
              goal: data.caloriesGoal,
              activeMinutes: data.activeMinutes,
            ),
            const SizedBox(height: 30),
            Text('This week', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Active calories across the last seven days',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            AnimateOnVisible(
              builder: (context, visible) => _WeeklyCaloriesCard(
                calories: health.weeklyCalories,
                play: visible,
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class _CaloriesOverviewCard extends StatelessWidget {
  const _CaloriesOverviewCard({
    required this.calories,
    required this.goal,
    required this.activeMinutes,
  });

  final int calories;
  final int goal;
  final int activeMinutes;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Row(
          children: [
            Expanded(
                child: _CaloriesStat(
                    value: '$calories', label: 'Burned', tint: AppColors.red)),
            const MetricStatDivider(),
            Expanded(
                child: _CaloriesStat(
                    value: '$goal', label: 'Goal', tint: AppColors.yellow)),
            const MetricStatDivider(),
            Expanded(
                child: _CaloriesStat(
                    value: '$activeMinutes min',
                    label: 'Active time',
                    tint: AppColors.green)),
          ],
        ),
      );
}

class _CaloriesStat extends StatelessWidget {
  const _CaloriesStat(
      {required this.value, required this.label, required this.tint});
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: tint, fontWeight: FontWeight.w700, fontSize: 17)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      );
}

class _WeeklyCaloriesCard extends StatelessWidget {
  const _WeeklyCaloriesCard({required this.calories, required this.play});
  final List<int> calories;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final total = calories.fold(0, (sum, value) => sum + value);
    final average = calories.isEmpty ? 0 : (total / calories.length).round();
    final best = calories.isEmpty ? 0 : calories.reduce(math.max);
    return SoftCard(
      child: Column(
        children: [
          SizedBox(
              height: 142,
              child: _WeeklyCaloriesChart(calories: calories, play: play)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _CaloriesStat(
                      value: '$total',
                      label: 'Last 7 days',
                      tint: AppColors.red)),
              const MetricStatDivider(),
              Expanded(
                  child: _CaloriesStat(
                      value: '$average',
                      label: 'Daily average',
                      tint: AppColors.yellow)),
              const MetricStatDivider(),
              Expanded(
                  child: _CaloriesStat(
                      value: '$best',
                      label: 'Best day',
                      tint: AppColors.green)),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeeklyCaloriesChart extends StatelessWidget {
  const _WeeklyCaloriesChart({required this.calories, required this.play});
  final List<int> calories;
  final bool play;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: play ? 1 : 0),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) {
          final maxValue = calories.fold(1, math.max).toDouble();
          final labels = metricWeekdayLabels(DateTime.now());
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (index) {
              final value = index < calories.length ? calories[index] : 0;
              final height = 12 + 85 * value / maxValue * progress;
              return Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('$value',
                        style: const TextStyle(
                            fontSize: 9, color: AppColors.muted)),
                    const SizedBox(height: 5),
                    Container(
                      height: height,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: AppColors.red
                            .withValues(alpha: .18 + .72 * progress),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(labels[index],
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.muted)),
                  ],
                ),
              );
            }),
          );
        },
      );
}
