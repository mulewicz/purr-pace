import 'package:flutter/material.dart';

import '../../theme.dart';

class CalendarHeader extends StatelessWidget {
  const CalendarHeader({
    super.key,
    required this.avatar,
    required this.name,
    required this.onAdd,
    required this.onSettings,
  });

  final String avatar;
  final String name;
  final VoidCallback onAdd;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 54,
          height: 54,
          padding: const EdgeInsets.all(3),
          decoration:
              BoxDecoration(color: context.appCard, shape: BoxShape.circle),
          child: ClipOval(child: Image.asset(avatar, fit: BoxFit.cover)),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your planner',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
        ),
        Image.asset(
          'assets/placeholders/cat_calendar.png',
          width: 52,
          height: 58,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 8),
        _HeaderButton(icon: Icons.add_rounded, onTap: onAdd),
        const SizedBox(width: 8),
        _HeaderButton(icon: Icons.tune_rounded, onTap: onSettings),
      ],
    );
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: context.appCard,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, color: context.appText),
      ),
    );
  }
}
