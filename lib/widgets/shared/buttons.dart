import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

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
