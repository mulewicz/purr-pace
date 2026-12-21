import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/health/health_provider.dart';
import '../../app/app_routes.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../providers/account/profile_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final data = health.data;
    final profile = context.watch<ProfileProvider>();

    return AppPage(
      bottomNavigationBar: HealthBottomNav(
        selectedIndex: 2,
        onHome: () => Navigator.pushNamedAndRemoveUntil(
            context, AppRoutes.home, (route) => false),
        onCenter: () => Navigator.pushNamed(context, AppRoutes.healthMetrics),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: .10),
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                profile.selectedAvatar,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 12),
            Text(profile.displayName,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 28),
            const SoftCard(
              color: AppColors.ink,
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Column(
                children: [
                  Text('Doctor visits',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                  SizedBox(height: 3),
                  Text('No visits added',
                      style: TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SoftCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileRow(
                    icon: Icons.directions_walk_outlined,
                    tint: AppColors.green,
                    title: 'Steps passed',
                    subtitle: '${data.steps}',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.steps),
                  ),
                  _ProfileRow(
                    icon: Icons.water_drop_outlined,
                    tint: AppColors.cyan,
                    title: 'Water balance',
                    subtitle: '${data.water.toStringAsFixed(2)}l / 2.0l',
                    onTap: () => Navigator.pushNamed(context, AppRoutes.water),
                  ),
                  _ProfileRow(
                    icon: Icons.local_fire_department_outlined,
                    tint: AppColors.red,
                    title: 'Calories burned',
                    subtitle: '${data.calories}',
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.calories),
                  ),
                  _ProfileRow(
                    icon: Icons.device_thermostat,
                    tint: AppColors.blue,
                    title: 'Temperature',
                    subtitle: health.hasBodyTemperature
                        ? '${data.temperature.toStringAsFixed(1)}°'
                        : 'No data available',
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.temperature),
                  ),
                  _ProfileRow(
                    icon: Icons.nightlight_round,
                    tint: AppColors.purple,
                    title: 'Sleep',
                    subtitle: _profileSleepLabel(health.sleepSummary.asleep),
                    isLast: true,
                    onTap: () => Navigator.pushNamed(context, AppRoutes.sleep),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _profileSleepLabel(Duration duration) {
  if (duration <= Duration.zero) return 'No sleep data yet';
  return '${duration.inHours} h ${duration.inMinutes.remainder(60).toString().padLeft(2, '0')} min';
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isLast = false,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(bottom: BorderSide(color: context.appLine)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: tint.withValues(alpha: .15), shape: BoxShape.circle),
              child: Icon(icon, color: tint, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
