import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app/app_routes.dart';
import '../../providers/health/health_provider.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/metrics/hydration_cat.dart';
import '../../widgets/metrics/water_amount_dialog.dart';
import '../../widgets/health/health_storage_status.dart';
import '../../widgets/health/health_targets_sheet.dart';

class WaterDetailScreen extends StatelessWidget {
  const WaterDetailScreen({
    super.key,
    this.embedded = false,
  });

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final data = health.data;

    return AppPage(
      bottomNavigationBar: embedded
          ? null
          : HealthBottomNav(
              selectedIndex: 1,
              onHome: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.home,
                (route) => false,
              ),
              onCenter: () => Navigator.pushNamed(
                context,
                AppRoutes.healthMetrics,
              ),
              onProfile: () => Navigator.pushNamed(
                context,
                AppRoutes.calendar,
              ),
            ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!embedded) const DetailTopBar(),
            const HealthStorageStatus(),
            const SizedBox(height: 24),
            const Center(
              child: Text('Hydration today',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
            const SizedBox(height: 3),
            Center(
              child: Text(
                '${data.water.toStringAsFixed(2)} L',
                style:
                    const TextStyle(fontSize: 38, fontWeight: FontWeight.w600),
              ),
            ),
            Center(
              child: Text('of ${data.waterGoal.toStringAsFixed(1)} L goal',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ),
            TextButton(
                onPressed: () => showHealthTargetsSheet(context),
                child: const Text('Edit daily targets')),
            const SizedBox(height: 18),
            Center(
              child: HydrationCat(amount: data.water, goal: data.waterGoal),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _WaterAddButton(
                    label: '+250 ml',
                    onTap: () => _addWater(context, .25),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _WaterAddButton(
                    label: '+500 ml',
                    onTap: () => _addWater(context, .5),
                  ),
                ),
                const SizedBox(width: 10),
                _WaterAddButton(
                  icon: Icons.edit_outlined,
                  onTap: () => _showCustomWaterAmount(context),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text('Today\'s intake',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Tap a quick amount to add it to your timeline.',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            _WaterTimeline(entries: health.waterHistory),
            const SizedBox(height: 30),
            Text('Reminders', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Stay on track through the day',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 14),
            _HydrationReminderCard(
              enabled: health.hydrationRemindersEnabled,
              intervalMinutes: health.hydrationReminderMinutes,
            ),
          ],
        ),
      ),
    );
  }
}

void _addWater(BuildContext context, double litres) {
  context.read<HealthProvider>().addWater(litres);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('+${(litres * 1000).round()} ml added')),
  );
}

Future<void> _showCustomWaterAmount(BuildContext context) async {
  final amount = await showWaterAmountDialog(context);
  if (amount != null && context.mounted) _addWater(context, amount / 1000);
}

class _WaterAddButton extends StatelessWidget {
  const _WaterAddButton({this.label, this.icon, required this.onTap});

  final String? label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.cyan.withValues(alpha: .2),
          foregroundColor: context.appText,
          elevation: 0,
          minimumSize: Size(icon == null ? 0 : 48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 13),
        ),
        child: icon == null
            ? Text(label!, style: const TextStyle(fontWeight: FontWeight.w600))
            : Icon(icon, size: 20),
      );
}

class _WaterTimeline extends StatelessWidget {
  const _WaterTimeline({required this.entries});

  final List<WaterIntakeEntry> entries;

  @override
  Widget build(BuildContext context) => SoftCard(
        padding: entries.isEmpty ? const EdgeInsets.all(22) : EdgeInsets.zero,
        child: entries.isEmpty
            ? const Column(
                children: [
                  Icon(Icons.water_drop_outlined,
                      color: AppColors.cyan, size: 30),
                  SizedBox(height: 10),
                  Text("Start to drink — you're not a cactus!",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  SizedBox(height: 4),
                  Text('Your first glass will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              )
            : Column(
                children: [
                  for (var index = 0;
                      index < entries.length && index < 5;
                      index++) ...[
                    _WaterTimelineRow(entry: entries[index]),
                    if (index < entries.length - 1 && index < 4)
                      const Divider(height: 1),
                  ],
                ],
              ),
      );
}

class _WaterTimelineRow extends StatelessWidget {
  const _WaterTimelineRow({required this.entry});

  final WaterIntakeEntry entry;

  @override
  Widget build(BuildContext context) {
    final time =
        '${entry.recordedAt.hour.toString().padLeft(2, '0')}:${entry.recordedAt.minute.toString().padLeft(2, '0')}';
    return ListTile(
      dense: true,
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
            color: AppColors.cyan.withValues(alpha: .14),
            shape: BoxShape.circle),
        child: const Icon(Icons.water_drop_rounded,
            color: AppColors.blue, size: 18),
      ),
      title: Text(time, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: Text('${entry.amountMl} ml',
          style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _HydrationReminderCard extends StatelessWidget {
  const _HydrationReminderCard({
    required this.enabled,
    required this.intervalMinutes,
  });

  final bool enabled;
  final int intervalMinutes;

  @override
  Widget build(BuildContext context) => SoftCard(
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: .14),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.notifications_active_outlined,
                      color: AppColors.blue, size: 21),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hydration reminders',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      SizedBox(height: 2),
                      Text('Gentle prompts during the day',
                          style:
                              TextStyle(color: AppColors.muted, fontSize: 11)),
                    ],
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: context
                      .read<HealthProvider>()
                      .setHydrationRemindersEnabled,
                ),
              ],
            ),
            if (enabled) ...[
              const Divider(height: 24),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  const Text('Remind me every', style: TextStyle(fontSize: 12)),
                  DropdownButton<int>(
                    value: intervalMinutes,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 60, child: Text('1 hour')),
                      DropdownMenuItem(value: 120, child: Text('2 hours')),
                      DropdownMenuItem(value: 180, child: Text('3 hours')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        context
                            .read<HealthProvider>()
                            .setHydrationReminderMinutes(value);
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      );
}
