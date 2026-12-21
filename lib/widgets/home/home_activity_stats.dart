import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../common.dart';

class HomeActivityStatsCard extends StatelessWidget {
  const HomeActivityStatsCard({
    super.key,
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
            child: _HomeActivityStat(
              icon: Icons.local_fire_department_outlined,
              value: '$calories',
              label: 'kcal',
              tint: AppColors.red,
            ),
          ),
          const _HomeActivityDivider(),
          Expanded(
            child: _HomeActivityStat(
              icon: Icons.route_outlined,
              value: distanceKm.toStringAsFixed(1),
              label: 'km',
              tint: AppColors.green,
            ),
          ),
          const _HomeActivityDivider(),
          Expanded(
            child: _HomeActivityStat(
              icon: Icons.schedule_rounded,
              value: '$activeMinutes',
              label: 'min',
              tint: AppColors.cyan,
            ),
          ),
          const _HomeActivityDivider(),
          Expanded(
            child: _HomeActivityStat(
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

class _HomeActivityStat extends StatelessWidget {
  const _HomeActivityStat({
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
    final targetValue = double.tryParse(value) ?? 0.0;

    final decimalPlaces =
        value.contains('.') ? value.split('.').last.length : 0;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0,
        end: targetValue,
      ),
      duration: const Duration(
        milliseconds: 1100,
      ),
      curve: Curves.easeOutCubic,
      builder: (
        context,
        animatedValue,
        child,
      ) {
        final displayValue = decimalPlaces > 0
            ? animatedValue.toStringAsFixed(
                decimalPlaces,
              )
            : animatedValue.round().toString();

        return Column(
          children: [
            AnimatedScale(
              scale: animatedValue > 0 ? 1.0 : .85,
              duration: const Duration(
                milliseconds: 450,
              ),
              curve: Curves.easeOutBack,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: tint,
                  size: 19,
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              displayValue,
              style: TextStyle(
                color: context.appText,
                fontSize: 19,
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
      },
    );
  }
}

class _HomeActivityDivider extends StatelessWidget {
  const _HomeActivityDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 48,
      color: context.appLine,
    );
  }
}

class HomeCalorieRings extends StatelessWidget {
  const HomeCalorieRings({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Container(
          width: 106,
          height: 106,
          decoration: const BoxDecoration(
              color: Color(0xFFFBEAEB), shape: BoxShape.circle),
        ),
        Container(
          width: 82,
          height: 82,
          decoration: const BoxDecoration(
              color: Color(0xFFF7C8CA), shape: BoxShape.circle),
        ),
        Container(
          width: 55,
          height: 55,
          decoration: const BoxDecoration(
              color: AppColors.pink, shape: BoxShape.circle),
        ),
      ],
    );
  }
}
