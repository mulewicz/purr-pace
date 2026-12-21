import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class HomeGoalProgressRow extends StatelessWidget {
  const HomeGoalProgressRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.progress,
    required this.tint,
  });

  final IconData icon;
  final String title;
  final String value;
  final double progress;
  final Color tint;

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

        final animationFraction =
            targetProgress <= 0 ? 0.0 : animatedProgress / targetProgress;

        final animatedValue = _animateGoalValue(
          value,
          animationFraction,
        );

        return Row(
          children: [
            AnimatedContainer(
              duration: const Duration(
                milliseconds: 350,
              ),
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: tint.withValues(
                  alpha: .08 + animatedProgress * .08,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: tint,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$percentage%',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    animatedValue,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: animatedProgress,
                      minHeight: 6,
                      color: tint,
                      backgroundColor: tint.withValues(alpha: .12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

String _animateGoalValue(
  String originalValue,
  double animationFraction,
) {
  final match = RegExp(
    r'^(\d+(?:\.\d+)?)',
  ).firstMatch(originalValue);

  if (match == null) {
    return originalValue;
  }

  final originalNumber = match.group(1)!;

  final target = double.tryParse(originalNumber) ?? 0;

  final decimals =
      originalNumber.contains('.') ? originalNumber.split('.').last.length : 0;

  final animated = target *
      animationFraction.clamp(
        0.0,
        1.0,
      );

  final formatted = decimals == 0
      ? animated.round().toString()
      : animated.toStringAsFixed(
          decimals,
        );

  return originalValue.replaceFirst(
    originalNumber,
    formatted,
  );
}
