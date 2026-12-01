import '../../widgets/metrics/step_history_panel.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../main.dart';
import '../../providers/health_provider.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

import '../../widgets/metrics/metric_progress_ring.dart';
import '../../widgets/metrics/metric_stat_divider.dart';

class StepsDetailScreen extends StatelessWidget {
  const StepsDetailScreen({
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
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DetailTopBar(),
            const SizedBox(height: 20),
            const Center(
              child: Text(
                'Today',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: MetricProgressRing(
                amount: data.steps,
                label: 'steps',
                icon: Icons.directions_walk_rounded,
                color: AppColors.green,
                goal: data.stepsGoal,
                progress: health.stepsProgress,
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '${(data.stepsGoal - data.steps).clamp(0, data.stepsGoal)} steps remaining',
                style: const TextStyle(
                    color: AppColors.green, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
            _StepsStatsCard(
              calories: data.calories,
              distanceKm: data.distanceKm,
              activeMinutes: data.activeMinutes,
              floors: data.floors,
            ),
            const SizedBox(height: 30),
            _StepsHighlights(
              distanceKm: data.distanceKm,
              streakDays: data.streakDays,
              bestSteps: health.bestRecordedStepDay,
              averageSteps: health.averageRecordedSteps,
            ),
            const SizedBox(height: 30),
            const _StepsActivitySection(),
            const SizedBox(height: 30),
            Text('Hourly activity',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Your movement throughout today',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            AnimateOnVisible(
              builder: (context, visible) => SoftCard(
                padding: const EdgeInsets.fromLTRB(14, 18, 14, 12),
                child: SizedBox(
                  height: 158,
                  child: _HourlyActivityHistogram(play: visible),
                ),
              ),
            ),
            const SizedBox(height: 30),
            Text('Calories breakdown',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Energy used today',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            AnimateOnVisible(
              builder: (context, visible) =>
                  _CaloriesBreakdownCard(play: visible),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

class _StepsStatsCard extends StatelessWidget {
  const _StepsStatsCard({
    required this.calories,
    required this.distanceKm,
    required this.activeMinutes,
    required this.floors,
  });

  final int calories;
  final double distanceKm;
  final int activeMinutes;
  final int floors;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 10,
      ),
      child: Row(
        children: [
          Expanded(
            child: _StepsStatItem(
              icon: Icons.local_fire_department_outlined,
              value: '$calories',
              label: 'kcal',
              tint: AppColors.red,
            ),
          ),
          const MetricStatDivider(),
          Expanded(
            child: _StepsStatItem(
              icon: Icons.route_outlined,
              value: distanceKm.toStringAsFixed(1),
              label: 'km',
              tint: AppColors.green,
            ),
          ),
          const MetricStatDivider(),
          Expanded(
            child: _StepsStatItem(
              icon: Icons.schedule_rounded,
              value: '$activeMinutes',
              label: 'min',
              tint: AppColors.cyan,
            ),
          ),
          const MetricStatDivider(),
          Expanded(
            child: _StepsStatItem(
              icon: Icons.stairs_outlined,
              value: '$floors',
              label: 'floors',
              tint: AppColors.blue,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepsStatItem extends StatelessWidget {
  const _StepsStatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: .12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: tint,
            size: 18,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          value,
          style: TextStyle(
            color: context.appText,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _StepsHighlights extends StatelessWidget {
  const _StepsHighlights(
      {required this.distanceKm,
      required this.streakDays,
      required this.bestSteps,
      required this.averageSteps});

  final double distanceKm;
  final int streakDays;
  final int? bestSteps, averageSteps;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _StepHighlight(
                  icon: Icons.emoji_events_outlined,
                  tint: AppColors.yellow,
                  value: bestSteps?.toString() ?? '—',
                  label: 'Best recorded'),
            ),
            const MetricStatDivider(),
            Expanded(
              child: _StepHighlight(
                  icon: Icons.bar_chart_rounded,
                  tint: AppColors.green,
                  value: averageSteps?.toString() ?? '—',
                  label: 'Recorded avg'),
            ),
            const MetricStatDivider(),
            Expanded(
              child: _StepHighlight(
                  icon: Icons.route_outlined,
                  tint: AppColors.cyan,
                  value: distanceKm.toStringAsFixed(1),
                  label: 'Distance km'),
            ),
            const MetricStatDivider(),
            Expanded(
              child: _StepHighlight(
                  icon: Icons.local_fire_department_outlined,
                  tint: AppColors.red,
                  value: '$streakDays',
                  label: 'Goal streak'),
            ),
          ],
        ),
      );
}

class _StepHighlight extends StatelessWidget {
  const _StepHighlight({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Icon(icon, color: tint, size: 19),
          const SizedBox(height: 8),
          Text(value,
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 9)),
        ],
      );
}

class _StepsActivitySection extends StatelessWidget {
  const _StepsActivitySection();
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Steps activity', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        const SoftCard(child: StepHistoryPanel()),
      ]);
}

class _HourlyActivityHistogram extends StatelessWidget {
  const _HourlyActivityHistogram({required this.play});
  final bool play;
  @override
  Widget build(BuildContext context) => const Center(
      child: Text('Hourly step data is not available yet.',
          textAlign: TextAlign.center));
}

class _CaloriesBreakdownCard extends StatelessWidget {
  const _CaloriesBreakdownCard({required this.play});
  final bool play;
  @override
  Widget build(BuildContext context) => SoftCard(
          child: Column(children: [
        Text(
            '${context.watch<HealthProvider>().data.calories} kcal active energy',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const Text('Energy by activity is not available yet.',
            textAlign: TextAlign.center),
      ]));
}
