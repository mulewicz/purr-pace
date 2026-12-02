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
            top: 7,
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
