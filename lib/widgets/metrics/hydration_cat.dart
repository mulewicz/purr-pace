import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class HydrationCat extends StatefulWidget {
  const HydrationCat({super.key, required this.amount, required this.goal});

  final double amount;
  final double goal;

  @override
  State<HydrationCat> createState() => _HydrationCatState();
}

class _HydrationCatState extends State<HydrationCat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pour = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 920),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant HydrationCat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.amount > oldWidget.amount &&
        !MediaQuery.disableAnimationsOf(context)) {
      _pour.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.goal > 0
        ? (widget.amount / widget.goal).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Semantics(
      image: true,
      label: 'Hydration progress',
      value: '${(100 * progress).round()}%',
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 350),
        child: AspectRatio(
          aspectRatio: 3 / 2,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, level, _) => AnimatedBuilder(
              animation: _pour,
              child: Image.asset(
                'assets/hydration_cat.png',
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              builder: (context, artwork) {
                final phase = reduceMotion ? 1.0 : _pour.value;
                return Transform.rotate(
                  angle: .035 *
                      math.sin(math.pi * phase) *
                      math.sin(phase * 4 * math.pi),
                  child: CustomPaint(
                    foregroundPainter: _HydrationWaterPainter(
                      level: level,
                      phase: phase,
                    ),
                    child: SizedBox.expand(child: artwork),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// Coordinates match the 1536 × 1024 hydration illustration.
class _HydrationWaterPainter extends CustomPainter {
  const _HydrationWaterPainter({required this.level, required this.phase});

  final double level;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1536, size.height / 1024);

    final window = Path()
      ..moveTo(504, 249)
      ..quadraticBezierTo(724, 270, 950, 249)
      ..cubicTo(931, 440, 888, 647, 741, 660)
      ..cubicTo(589, 670, 533, 518, 504, 249)
      ..close();
    canvas.drawPath(
      window,
      Paint()..color = const Color(0xFFF0EAF3),
    );

    final water = Paint()
      ..color = Color.alphaBlend(
        AppColors.cyan.withValues(alpha: .2),
        AppColors.paper,
      );
    canvas.save();
    canvas.clipPath(window);
    if (level > 0) {
      final surface = 660 - level * 420;
      final wave = 7 + 16 * math.sin(math.pi * phase);
      final liquid = Path()
        ..moveTo(480, surface)
        ..cubicTo(563, surface - wave, 650, surface + wave, 735, surface)
        ..quadraticBezierTo(845, surface - wave, 980, surface)
        ..lineTo(980, 670)
        ..lineTo(480, 670)
        ..close();
      canvas.drawPath(liquid, water);
    }
    canvas.restore();

    if (phase < .67) {
      final stream = Paint()
        ..color = water.color.withValues(
          alpha: math.sin(phase / .67 * math.pi),
        )
        ..strokeWidth = 19
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(728 + 35 * (1 - phase), 170 * phase),
          const Offset(728, 207), stream);
      canvas.save();
      canvas.clipPath(window);
      canvas.drawLine(const Offset(728, 249),
          Offset(728, math.max(249, 660 - level * 420)), stream);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HydrationWaterPainter oldDelegate) =>
      level != oldDelegate.level || phase != oldDelegate.phase;
}
