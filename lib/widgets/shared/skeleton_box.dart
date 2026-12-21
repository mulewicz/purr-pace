import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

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
