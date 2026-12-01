import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme.dart';
import '../common.dart';
import 'calendar_presentation.dart';

class CycleSummaryCard extends StatelessWidget {
  const CycleSummaryCard({
    super.key,
    required this.cycleDay,
    required this.daysUntilNext,
    required this.expectedDate,
    required this.cycleLength,
    required this.periodLength,
    required this.onLog,
    required this.onCycleStart,
  });

  final int cycleDay;
  final int daysUntilNext;
  final DateTime expectedDate;
  final int cycleLength;
  final int periodLength;
  final VoidCallback onLog;
  final VoidCallback onCycleStart;

  @override
  Widget build(BuildContext context) {
    final ovulationDay = math.max(1, cycleLength - 14);
    return AnimateOnVisible(
      visibleFraction: .08,
      builder: (context, hasBeenVisible) => Container(
        padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(30),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.favorite_rounded, color: AppColors.pink),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Cycle overview',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
                TextButton(
                  onPressed: onCycleStart,
                  style: TextButton.styleFrom(foregroundColor: AppColors.pink),
                  child: const Text('Edit cycle'),
                ),
              ],
            ),
            SizedBox(
              width: 280,
              height: 280,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: hasBeenVisible ? 1 : 0),
                duration: const Duration(milliseconds: 1050),
                curve: Curves.easeOutCubic,
                builder: (context, animation, _) => Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size.square(272),
                      painter: _CycleRingPainter(
                        animation: animation,
                        cycleDay: cycleDay,
                        cycleLength: cycleLength,
                        periodLength: periodLength,
                        ovulationDay: ovulationDay,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$daysUntilNext',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 54,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -2,
                              height: 1,
                            )),
                        const SizedBox(height: 5),
                        const Text('days until your next period',
                            style:
                                TextStyle(color: Colors.white60, fontSize: 11)),
                        const SizedBox(height: 9),
                        Text('Today • cycle day $cycleDay',
                            style: const TextStyle(
                                color: AppColors.pink,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      color: AppColors.yellow, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        'Ovulation is estimated around day $ovulationDay',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11)),
                  ),
                  Text(calendarShortDate(expectedDate),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _CycleFact(label: 'Cycle day', value: '$cycleDay'),
                _CycleFact(
                    label: 'Expected', value: calendarShortDate(expectedDate)),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: onLog,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.pink,
                        foregroundColor: AppColors.ink,
                      ),
                      child: const Text('Log today'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleFact extends StatelessWidget {
  const _CycleFact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white54, fontSize: 10)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}

class _CycleRingPainter extends CustomPainter {
  const _CycleRingPainter({
    required this.animation,
    required this.cycleDay,
    required this.cycleLength,
    required this.periodLength,
    required this.ovulationDay,
  });

  final double animation;
  final int cycleDay;
  final int cycleLength;
  final int periodLength;
  final int ovulationDay;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 22;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final track = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    final periodArc = Paint()
      ..color = AppColors.pink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round;
    final progressArc = Paint()
      ..color = const Color(0xFFF7C1CF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    final periodSweep = 2 * math.pi * periodLength / cycleLength;
    canvas.drawArc(rect, -math.pi / 2, periodSweep, false, periodArc);

    final dayProgress = (cycleDay / cycleLength).clamp(0.0, 1.0);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * dayProgress * animation,
      false,
      progressArc,
    );

    final ovulationAngle =
        -math.pi / 2 + 2 * math.pi * (ovulationDay - .5) / cycleLength;
    final ovulationPoint = Offset(
      center.dx + radius * math.cos(ovulationAngle),
      center.dy + radius * math.sin(ovulationAngle),
    );
    final ovulationOuter = Paint()..color = AppColors.yellow;
    final ovulationInner = Paint()..color = AppColors.ink;
    canvas.drawCircle(ovulationPoint, 8, ovulationOuter);
    canvas.drawCircle(ovulationPoint, 3, ovulationInner);

    final todayAngle = -math.pi / 2 +
        2 * math.pi * ((cycleDay - .5) / cycleLength) * animation;
    final todayPoint = Offset(
      center.dx + radius * math.cos(todayAngle),
      center.dy + radius * math.sin(todayAngle),
    );
    final todayOuter = Paint()..color = Colors.white;
    final todayInner = Paint()..color = AppColors.deepRed;
    canvas.drawCircle(todayPoint, 11, todayOuter);
    canvas.drawCircle(todayPoint, 5, todayInner);

    final dotPaint = Paint()..color = Colors.white24;
    for (var index = 0; index < cycleLength; index += 2) {
      final angle = -math.pi / 2 + 2 * math.pi * index / cycleLength;
      final point = Offset(
        center.dx + (radius - 31) * math.cos(angle),
        center.dy + (radius - 31) * math.sin(angle),
      );
      canvas.drawCircle(point, 1.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CycleRingPainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.cycleDay != cycleDay ||
      oldDelegate.cycleLength != cycleLength ||
      oldDelegate.periodLength != periodLength ||
      oldDelegate.ovulationDay != ovulationDay;
}
