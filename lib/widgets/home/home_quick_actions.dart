import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../common.dart';

class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({
    super.key,
    required this.onWater,
    required this.onWorkout,
    required this.onSymptoms,
    required this.onEvent,
  });

  final VoidCallback onWater;
  final VoidCallback onWorkout;
  final VoidCallback onSymptoms;
  final VoidCallback onEvent;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Quick actions',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                    child: _QuickAction(
                        icon: Icons.water_drop_rounded,
                        label: 'Add water',
                        tint: AppColors.cyan,
                        onTap: onWater)),
                Expanded(
                    child: _QuickAction(
                        icon: Icons.play_arrow_rounded,
                        label: 'Start workout',
                        tint: AppColors.green,
                        onTap: onWorkout)),
                Expanded(
                    child: _QuickAction(
                        icon: Icons.health_and_safety_outlined,
                        label: 'Log symptoms',
                        tint: AppColors.pink,
                        onTap: onSymptoms)),
                Expanded(
                    child: _QuickAction(
                        icon: Icons.add_circle_outline_rounded,
                        label: 'Add event',
                        tint: AppColors.yellow,
                        onTap: onEvent)),
              ],
            ),
          ],
        ),
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: tint.withValues(alpha: .14), shape: BoxShape.circle),
                child: Icon(icon, color: tint, size: 20),
              ),
              const SizedBox(height: 7),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9, height: 1.15)),
            ],
          ),
        ),
      );
}

class HomeDailyRecommendation extends StatelessWidget {
  const HomeDailyRecommendation({
    super.key,
    required this.remainingWaterMl,
    required this.stepsRemaining,
  });

  final int remainingWaterMl;
  final int stepsRemaining;

  @override
  Widget build(BuildContext context) {
    final hydrationAdvice = remainingWaterMl > 0;
    final title = hydrationAdvice ? 'Hydration check' : 'Movement check';
    final advice = hydrationAdvice
        ? 'You are $remainingWaterMl ml behind your hydration goal.'
        : stepsRemaining > 0
            ? 'You have $stepsRemaining steps left to reach today\'s goal.'
            : 'Your activity goal is complete — great work.';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.blueBackground,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_rounded, color: AppColors.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(advice,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
