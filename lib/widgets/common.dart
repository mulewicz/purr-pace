import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

class AppPage extends StatelessWidget {
  const AppPage({
    required this.child,
    this.backgroundColor,
    this.bottomNavigationBar,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final Widget child;
  final Color? backgroundColor;
  final Widget? bottomNavigationBar;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor ?? context.appBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
      bottomNavigationBar: bottomNavigationBar == null
          ? null
          : Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: bottomNavigationBar,
              ),
            ),
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.color,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final double borderRadius;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? context.appCard,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x17000000),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: card,
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    required this.height,
    this.width = double.infinity,
    this.radius = 16,
    super.key,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: .35, end: .8),
        duration: const Duration(milliseconds: 850),
        curve: Curves.easeInOut,
        onEnd: () {},
        builder: (context, opacity, _) => Opacity(
          opacity: opacity,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: context.isDarkMode ? Colors.white12 : AppColors.line,
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
        ),
      );
}

class GraphicPlaceholder extends StatelessWidget {
  const GraphicPlaceholder({
    required this.label,
    this.width = double.infinity,
    this.height = 180,
    this.dark = false,
    this.circular = false,
    this.icon,
    super.key,
  });

  final String label;
  final double width;
  final double height;
  final bool dark;
  final bool circular;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final useDark = dark || context.isDarkMode;
    final foreground = useDark ? Colors.white70 : AppColors.muted;
    final background =
        useDark ? const Color(0xFF1B1B21) : const Color(0xFFF4F4F4);
    final border = useDark ? Colors.white12 : const Color(0xFFE0E0E0);

    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: circular ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circular ? null : BorderRadius.circular(26),
        border: Border.all(color: border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? Icons.image_outlined, color: foreground, size: 34),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: foreground, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.dark = true,
    this.height = 58,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final bool dark;
  final double height;

  @override
  Widget build(BuildContext context) {
    final useDarkTheme = context.isDarkMode;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: dark
              ? (useDarkTheme ? AppColors.yellow : AppColors.ink)
              : context.appCard,
          foregroundColor: dark
              ? (useDarkTheme ? AppColors.ink : Colors.white)
              : context.appText,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Text(label),
      ),
    );
  }
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(
      {required this.label, required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: context.appText,
          side: BorderSide(color: context.appLine),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Text(label),
      ),
    );
  }
}

class TinyHandle extends StatelessWidget {
  const TinyHandle({this.dark = false, super.key});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final useDark = dark || context.isDarkMode;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 15,
          height: 5,
          decoration: BoxDecoration(
            color: useDark ? Colors.white : AppColors.ink,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 4,
          height: 4,
          decoration: BoxDecoration(
            color: useDark ? Colors.white24 : Colors.black12,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class DetailTopBar extends StatelessWidget {
  const DetailTopBar({this.onBack, this.onDone, this.dark = false, super.key});

  final VoidCallback? onBack;
  final VoidCallback? onDone;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final useDark = dark || context.isDarkMode;
    final color = useDark ? Colors.white : AppColors.ink;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack ?? () => Navigator.maybePop(context),
            icon:
                Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: color),
          ),
          const Spacer(),
          TinyHandle(dark: useDark),
          const Spacer(),
          InkWell(
            onTap: onDone ?? () => Navigator.maybePop(context),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 31,
              height: 31,
              decoration: BoxDecoration(
                color: useDark ? Colors.white : AppColors.ink,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 18,
                color: useDark ? AppColors.ink : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class HealthBottomNav extends StatelessWidget {
  const HealthBottomNav({
    this.selectedIndex = 0,
    this.onHome,
    this.onCenter,
    this.onProfile,
    this.dark = false,
    this.centerIcon = Icons.monitor_heart_outlined,
    super.key,
  });

  final int selectedIndex;
  final VoidCallback? onHome;
  final VoidCallback? onCenter;

  final VoidCallback? onProfile;

  final bool dark;
  final IconData centerIcon;

  @override
  Widget build(BuildContext context) {
    final useDark = dark || context.isDarkMode;
    final background = useDark ? AppColors.ink : Colors.white;
    final inactive = useDark ? Colors.white38 : AppColors.muted;
    final active = useDark ? Colors.white : AppColors.ink;

    return SizedBox(
      height: 94,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: 18,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: background,
                boxShadow: useDark
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x0F000000),
                          blurRadius: 18,
                          offset: Offset(0, -8),
                        ),
                      ],
              ),
            ),
          ),
          if (!useDark)
            Positioned.fill(
              child: CustomPaint(
                painter: _NavMoundPainter(),
              ),
            ),
          Positioned(
            left: 38,
            bottom: 18,
            child: _NavIcon(
              icon: Icons.home_outlined,
              active: selectedIndex == 0,
              activeColor: active,
              inactiveColor: inactive,
              onTap: onHome,
            ),
          ),
          Positioned(
            right: 38,
            bottom: 18,
            child: _NavIcon(
              icon: Icons.calendar_month_outlined,
              active: selectedIndex == 2,
              activeColor: active,
              inactiveColor: inactive,
              onTap: onProfile,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: useDark ? 7 : 0,
            child: Center(
              child: InkWell(
                onTap: onCenter,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 67,
                  height: 67,
                  decoration: BoxDecoration(
                    color: useDark ? Colors.white : AppColors.ink,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    centerIcon,
                    color: useDark ? AppColors.ink : Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.inactiveColor,
    this.onTap,
  });

  final IconData icon;
  final bool active;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? activeColor : inactiveColor, size: 26),
            const SizedBox(height: 3),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: active ? activeColor : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavMoundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.ink;
    final center = size.width / 2;
    final path = Path()
      ..moveTo(center - 58, size.height)
      ..cubicTo(center - 47, 63, center - 40, 35, center - 27, 19)
      ..cubicTo(center - 17, 7, center + 17, 7, center + 27, 19)
      ..cubicTo(center + 40, 35, center + 47, 63, center + 58, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class AnimateOnVisible extends StatefulWidget {
  const AnimateOnVisible({
    required this.builder,
    this.visibleFraction = .16,
    super.key,
  });

  final Widget Function(BuildContext context, bool hasBeenVisible) builder;
  final double visibleFraction;

  @override
  State<AnimateOnVisible> createState() => _AnimateOnVisibleState();
}

class _AnimateOnVisibleState extends State<AnimateOnVisible> {
  final GlobalKey _childKey = GlobalKey();
  ScrollPosition? _position;
  bool _hasBeenVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextPosition = Scrollable.maybeOf(context)?.position;
    if (_position == nextPosition) return;
    _position?.removeListener(_checkVisibility);
    _position = nextPosition;
    _position?.addListener(_checkVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  @override
  void dispose() {
    _position?.removeListener(_checkVisibility);
    super.dispose();
  }

  void _checkVisibility() {
    if (!mounted || _hasBeenVisible) return;
    final renderObject = _childKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    final rect = renderObject.localToGlobal(Offset.zero) & renderObject.size;
    final viewport = Offset.zero & MediaQuery.sizeOf(context);
    final visibleHeight = rect.intersect(viewport).height;
    final isVisible = visibleHeight >= rect.height * widget.visibleFraction;

    if (isVisible) setState(() => _hasBeenVisible = true);
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
        key: _childKey,
        child: widget.builder(context, _hasBeenVisible),
      );
}

class PulseLine extends StatefulWidget {
  const PulseLine({
    this.color = AppColors.pink,
    this.height = 54,
    this.play = false,
    super.key,
  });

  final Color color;
  final double height;
  final bool play;

  @override
  State<PulseLine> createState() => _PulseLineState();
}

class _PulseLineState extends State<PulseLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.play) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant PulseLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.play && !oldWidget.play) {
      _controller.forward(from: 0).whenComplete(() {
        if (mounted && widget.play) _controller.repeat();
      });
    } else if (!widget.play && oldWidget.play) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _PulsePainter(
            widget.color,
            progress: widget.play ? _controller.value : 1,
            animate: widget.play,
          ),
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  const _PulsePainter(this.color,
      {required this.progress, required this.animate});

  final Color color;
  final double progress;
  final bool animate;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.7
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final y = size.height * .58;
    final points = <Offset>[
      Offset(0, y),
      Offset(size.width * .18, y),
      Offset(size.width * .23, y - 4),
      Offset(size.width * .27, y - 33),
      Offset(size.width * .31, y + 28),
      Offset(size.width * .37, y),
      Offset(size.width * .46, y),
      Offset(size.width * .50, y - 20),
      Offset(size.width * .55, y + 13),
      Offset(size.width * .61, y),
      Offset(size.width, y),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    if (!animate) {
      canvas.drawPath(path, paint);
      return;
    }

    final basePaint = Paint()
      ..color = color.withValues(alpha: .18)
      ..strokeWidth = paint.strokeWidth
      ..style = paint.style
      ..strokeCap = paint.strokeCap
      ..strokeJoin = paint.strokeJoin;
    canvas.drawPath(path, basePaint);
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.progress != progress ||
      oldDelegate.animate != animate;
}

class MetricPill extends StatelessWidget {
  const MetricPill({
    required this.icon,
    required this.value,
    required this.label,
    required this.tint,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: tint.withValues(alpha: .13), shape: BoxShape.circle),
                child: Icon(icon, color: tint, size: 21),
              ),
              const SizedBox(height: 10),
              Text(value,
                  style: const TextStyle(color: Colors.white, fontSize: 20)),
              const SizedBox(height: 2),
              Text(label,
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}

class QuantityStepper extends StatefulWidget {
  const QuantityStepper({
    required this.initialValue,
    required this.unit,
    this.step = 1,
    this.decimals = 0,
    super.key,
  });

  final double initialValue;
  final String unit;
  final double step;
  final int decimals;

  @override
  State<QuantityStepper> createState() => _QuantityStepperState();
}

class _QuantityStepperState extends State<QuantityStepper> {
  late double value;

  @override
  void initState() {
    super.initState();
    value = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    final useDark = context.isDarkMode;
    return Column(
      children: [
        Container(
          width: 190,
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: useDark ? context.appElevatedCard : const Color(0xFFF0F0F0),
            borderRadius: BorderRadius.circular(34),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: () =>
                    setState(() => value = math.max(0.0, value - widget.step)),
                icon: const Icon(Icons.remove_rounded, color: AppColors.muted),
              ),
              const Spacer(),
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.ink,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: Color(0x28000000),
                        blurRadius: 14,
                        offset: Offset(0, 7)),
                  ],
                ),
                child: Text(
                  value.toStringAsFixed(widget.decimals),
                  style: const TextStyle(color: Colors.white, fontSize: 17),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => setState(() => value += widget.step),
                icon: const Icon(Icons.add_rounded, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(widget.unit,
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    );
  }
}

class WeekSelector extends StatelessWidget {
  const WeekSelector({this.dark = true, super.key});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final useDark = dark || context.isDarkMode;
    final days = [
      ('8', 'Fri', '82'),
      ('9', 'Sat', '85'),
      ('10', 'Sun', '85'),
      ('11', 'Mon', '95'),
      ('12', 'Tue', '75'),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 15, 13, 13),
      decoration: BoxDecoration(
        color: useDark ? AppColors.ink : context.appCard,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Column(
        children: [
          Row(
            children: List.generate(days.length, (index) {
              final selected = index == 4;
              final medium = index == 2;
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white
                        : medium
                            ? Colors.white12
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      Text(
                        days[index].$1,
                        style: TextStyle(
                          color: selected ? AppColors.ink : Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        days[index].$2,
                        style: TextStyle(
                          color: selected ? AppColors.muted : Colors.white54,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        days[index].$3,
                        style: TextStyle(
                          color: selected ? AppColors.inkSoft : Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.favorite_rounded,
                  color: AppColors.deepRed, size: 15),
              const SizedBox(width: 7),
              Text(
                '75 bpm, 120 sys, 75 dia Avg',
                style: TextStyle(
                    color: useDark ? Colors.white70 : AppColors.muted,
                    fontSize: 11),
              ),
              const Spacer(),
              Text(
                '10 April',
                style: TextStyle(
                    color: useDark ? Colors.white70 : AppColors.muted,
                    fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
