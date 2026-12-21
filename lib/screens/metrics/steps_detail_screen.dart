import '../../widgets/metrics/step_history_panel.dart';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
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
            if (!embedded) const DetailTopBar(),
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
            Center(
                child: Image.asset(
              'assets/cat_steps.png',
              width: 136,
              height: 76,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            )),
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
            _HourlyActivityHistogram(steps: health.hourlySteps),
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
  const _HourlyActivityHistogram({required this.steps});
  final List<int?> steps;

  @override
  Widget build(BuildContext context) {
    final peak = steps.whereType<int>().fold(1, (a, b) => a > b ? a : b);
    if (steps.every((value) => value == null)) {
      return const SoftCard(child: Text('No hourly step samples available.'));
    }
    return SoftCard(
      child: SizedBox(
        height: 110,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var hour = 0; hour < steps.length; hour++)
              Expanded(
                child: Tooltip(
                  message: '$hour:00 · ${steps[hour]?.toString() ?? 'No data'}',
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: 2 + 105 * (steps[hour] ?? 0) / peak,
                    color:
                        steps[hour] == null ? AppColors.line : AppColors.green,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
