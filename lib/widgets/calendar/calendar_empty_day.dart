import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class CalendarEmptyDay extends StatelessWidget {
  const CalendarEmptyDay(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.button,
      required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final String button;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: context.appCard, borderRadius: BorderRadius.circular(22)),
        child: Column(
          children: [
            Icon(icon, color: AppColors.muted, size: 30),
            const SizedBox(height: 9),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 12),
            TextButton(onPressed: onTap, child: Text(button)),
          ],
        ),
      );
}
