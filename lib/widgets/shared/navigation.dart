import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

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
