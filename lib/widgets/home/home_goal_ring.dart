import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class HomeStepsGoalRing extends StatelessWidget {
  const HomeStepsGoalRing({
    super.key,
    required this.steps,
    required this.goal,
    required this.progress,
  });

  final int steps;
  final int goal;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final targetProgress = progress.clamp(0.0, 1.0).toDouble();

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: targetProgress,
      ),
      duration: const Duration(
        milliseconds: 1100,
      ),
      curve: Curves.easeOutCubic,
      builder: (
        context,
        animatedProgress,
        child,
      ) {
        final percentage = (animatedProgress * 100).round();

        final animatedSteps = targetProgress == 0
            ? 0
            : (steps * animatedProgress / targetProgress)
                .round()
                .clamp(0, steps);

        return SizedBox(
          width: 230,
          height: 230,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 215,
                height: 215,
                child: CircularProgressIndicator(
                  value: animatedProgress,
                  strokeWidth: 14,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.green.withValues(alpha: .12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.green,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percentage%',
                    style: const TextStyle(
                      color: AppColors.green,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$animatedSteps',
                    style: TextStyle(
                      color: context.appText,
                      fontSize: 44,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'of $goal steps',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class HomeSummaryMetric extends StatelessWidget {
  const HomeSummaryMetric({
    super.key,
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
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: .14),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: tint,
            size: 22,
          ),
        ),
        const SizedBox(height: 13),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
