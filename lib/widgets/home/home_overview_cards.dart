import 'package:material_ui/material_ui.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../app/theme.dart';
import '../common.dart';

class HomeDailyBriefingCard extends StatelessWidget {
  const HomeDailyBriefingCard({
    super.key,
    required this.name,
    required this.stepsProgress,
    required this.sleepLabel,
    required this.workoutsToday,
  });

  final String name;
  final double stepsProgress;
  final String sleepLabel;
  final int workoutsToday;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daily briefing, $name',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Here is your daily briefing.',
                style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 17),
            _BriefingLine(
              icon: Icons.nightlight_round,
              tint: AppColors.purple,
              text: sleepLabel == '—'
                  ? 'No sleep data available'
                  : 'Sleep: $sleepLabel',
            ),
            const SizedBox(height: 11),
            _BriefingLine(
              icon: Icons.directions_walk_rounded,
              tint: AppColors.green,
              text:
                  'You are at ${(stepsProgress * 100).round()}% of your step goal',
            ),
            const SizedBox(height: 11),
            _BriefingLine(
              icon: Icons.fitness_center_rounded,
              tint: AppColors.yellow,
              text: '$workoutsToday workouts logged today',
            ),
          ],
        ),
      );
}

class _BriefingLine extends StatelessWidget {
  const _BriefingLine(
      {required this.icon, required this.tint, required this.text});

  final IconData icon;
  final Color tint;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 25,
            height: 25,
            decoration: BoxDecoration(
                color: tint.withValues(alpha: .18), shape: BoxShape.circle),
            child: Icon(icon, color: tint, size: 14),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(text,
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      );
}

class HomeReadinessCard extends StatelessWidget {
  const HomeReadinessCard(
      {super.key,
      required this.stepsProgress,
      required this.sleepLabel,
      required this.pulse,
      required this.waterProgress});

  final double stepsProgress, waterProgress;
  final String sleepLabel;
  final int? pulse;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Today at a glance',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            const Text('Your recorded activity and health data.',
                style: TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ReadinessMetric(
                    icon: Icons.directions_run_rounded,
                    tint: AppColors.green,
                    value: '${(stepsProgress * 100).round()}%',
                    label: 'Activity',
                  ),
                ),
                Expanded(
                  child: _ReadinessMetric(
                    icon: Icons.nightlight_round,
                    tint: AppColors.purple,
                    value: sleepLabel,
                    label: 'Sleep',
                  ),
                ),
                Expanded(
                  child: _ReadinessMetric(
                    icon: Icons.favorite_outline_rounded,
                    tint: AppColors.pink,
                    value: pulse?.toString() ?? '—',
                    label: 'Latest pulse',
                  ),
                ),
                Expanded(
                  child: _ReadinessMetric(
                    icon: Icons.bolt_rounded,
                    tint: AppColors.yellow,
                    value: '${(waterProgress * 100).round()}%',
                    label: 'Water goal',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _ReadinessMetric extends StatelessWidget {
  const _ReadinessMetric({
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
          Icon(icon, color: tint, size: 18),
          const SizedBox(height: 7),
          Text(value,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 9)),
        ],
      );
}

class HomeNextEventCard extends StatelessWidget {
  const HomeNextEventCard(
      {super.key, required this.event, required this.onTap});

  final WorkCalendarEvent? event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = event?.title ?? 'No upcoming events today';
    final category = event?.category ?? 'Open your calendar to add an event.';
    final minute = event?.startMinute ?? 0;
    final time =
        '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
    return SoftCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: AppColors.yellow.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(15)),
            child: const Icon(Icons.event_available_rounded,
                color: AppColors.yellow),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Next event',
                    style: TextStyle(color: AppColors.muted, fontSize: 11)),
                const SizedBox(height: 3),
                Text(event == null ? title : '$title · $time',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(category,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
