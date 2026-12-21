import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../common.dart';

class SessionSummaryHeading extends StatelessWidget {
  const SessionSummaryHeading({
    required this.title,
    required this.subtitle,
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(subtitle,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      );
}

class SessionSummaryBox extends StatelessWidget {
  const SessionSummaryBox({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 460,
          minWidth: double.infinity,
        ),
        child: SoftCard(
          padding: const EdgeInsets.all(22),
          borderRadius: 30,
          child: child,
        ),
      );
}
