import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class MetricProgressRing extends StatelessWidget {
  const MetricProgressRing({
    required this.amount,
    required this.label,
    required this.icon,
    required this.color,
    required this.goal,
    required this.progress,
    super.key,
  });

  final int amount;
  final String label;
  final IconData icon;
  final Color color;
  final int goal;
  final double progress;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0).toDouble()),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => SizedBox(
          width: 246,
          height: 246,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 222,
                height: 222,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 17,
                  strokeCap: StrokeCap.round,
                  backgroundColor: color.withValues(alpha: .12),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 28),
                  const SizedBox(height: 6),
                  Text('$amount',
                      style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -2)),
                  Text(label,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('${(value * 100).round()}% of $goal',
                      style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 11)),
                ],
              ),
            ],
          ),
        ),
      );
}
