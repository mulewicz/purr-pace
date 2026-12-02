import 'dart:math' as math;

import 'package:flutter/material.dart';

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
          aspectRatio: 350 / 236,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, level, _) => AnimatedBuilder(
              animation: _pour,
              builder: (context, _) => CustomPaint(
                painter: _HydrationCatPainter(
                  level: level,
                  phase: reduceMotion ? 1 : _pour.value,
                  dark: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HydrationCatPainter extends CustomPainter {
  const _HydrationCatPainter({
    required this.level,
    required this.phase,
    required this.dark,
  });

  final double level;
  final double phase;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 350, size.height / 236);

    final fur = Paint()..color = const Color(0xFF2D2333);
    final tailPaint = Paint()..color = const Color(0xFF422D47);
    final water = Paint()..color = const Color(0xFF9CDCCB);
    final glass = Paint()
      ..color = dark ? const Color(0xFF675771) : const Color(0xFFEDE3F0);
    final rim = Paint()
      ..color = dark ? const Color(0xFFE1C9E5) : fur.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final motion = math.sin(math.pi * phase);

    canvas.drawOval(
      const Rect.fromLTWH(36, 206, 277, 22),
      Paint()..color = glass.color.withValues(alpha: .5),
    );

    canvas.save();
    canvas.translate(231, 153);
    canvas.rotate(.22 * motion * math.sin(phase * 4 * math.pi));
    final tail = Path()
      ..moveTo(-9, 6)
      ..cubicTo(16, 2, 20, -74, 62, -77)
      ..cubicTo(106, -80, 109, -16, 85, 7)
      ..cubicTo(70, 24, 50, 16, 51, 0)
      ..cubicTo(52, -15, 72, -28, 68, -40)
      ..cubicTo(62, -56, 47, -30, 43, -14)
      ..cubicTo(38, 9, 14, 33, -9, 26)
      ..close();
    canvas.drawPath(tail, tailPaint);
    canvas.restore();

    final cup = Path()
      ..moveTo(94, 43)
      ..cubicTo(88, 85, 77, 132, 89, 169)
      ..cubicTo(101, 225, 175, 234, 224, 202)
      ..cubicTo(262, 177, 251, 97, 236, 43)
      ..close();
    canvas.drawPath(cup, fur);

    final window = Path()
      ..moveTo(121, 51)
      ..lineTo(216, 51)
      ..cubicTo(211, 93, 210, 146, 174, 151)
      ..cubicTo(137, 155, 124, 114, 121, 51)
      ..close();
    canvas.drawPath(window, glass);
    canvas.save();
    canvas.clipPath(window);
    if (level > 0) {
      final surface = 155 - level * 111;
      final wave = 2 + 5 * motion;
      final liquid = Path()
        ..moveTo(112, surface)
        ..cubicTo(143, surface - wave, 155, surface + wave, 178, surface)
        ..quadraticBezierTo(201, surface - wave, 226, surface)
        ..lineTo(226, 158)
        ..lineTo(112, 158)
        ..close();
      canvas.drawPath(liquid, water);
    }
    canvas.restore();

    const opening = Rect.fromLTWH(94, 34, 142, 20);
    canvas.drawOval(opening, glass);
    canvas.drawOval(opening, rim);
    if (phase < .67) {
      canvas.drawLine(
        Offset(167 + (1 - phase) * 12, 45 * phase),
        const Offset(167, 47),
        Paint()
          ..color =
              water.color.withValues(alpha: math.sin(phase / .67 * math.pi))
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }

    final head = Path()
      ..moveTo(44, 148)
      ..quadraticBezierTo(35, 185, 71, 199)
      ..lineTo(77, 214)
      ..quadraticBezierTo(79, 220, 91, 202)
      ..quadraticBezierTo(114, 204, 129, 195)
      ..lineTo(149, 205)
      ..quadraticBezierTo(156, 207, 151, 185)
      ..quadraticBezierTo(174, 156, 141, 132)
      ..cubicTo(113, 111, 58, 114, 44, 148)
      ..close();
    canvas.drawPath(head, fur);
    final white = Paint()..color = const Color(0xFFFFF8FA);
    final ink = Paint()..color = const Color(0xFF1E1722);
    for (final x in [71.0, 124.0]) {
      canvas.drawOval(Rect.fromLTWH(x - 15, 145, 30, 28), white);
      canvas.drawCircle(Offset(x + 2, 161), 9, ink);
      canvas.drawCircle(Offset(x + 5, 157), 2.4, white);
    }
    final pink = Paint()..color = const Color(0xFFF4BDD4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(94, 170, 10, 6),
        const Radius.circular(3),
      ),
      pink,
    );
    for (final x in [57.0, 137.0]) {
      canvas.drawOval(Rect.fromLTWH(x, 176, 12, 5), pink);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HydrationCatPainter oldDelegate) =>
      level != oldDelegate.level ||
      phase != oldDelegate.phase ||
      dark != oldDelegate.dark;
}
