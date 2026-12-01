import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../main.dart';
import '../../providers/health_provider.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/water_amount_dialog.dart';
import '../../widgets/health_storage_status.dart';
import '../../widgets/health_targets_sheet.dart';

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
            const DetailTopBar(),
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
            AnimateOnVisible(
              builder: (context, visible) => _WaterBottle(
                amount: data.water,
                goal: data.waterGoal,
                play: visible,
              ),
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

class _WaterBottle extends StatelessWidget {
  const _WaterBottle({
    required this.amount,
    required this.goal,
    required this.play,
  });

  final double amount;
  final double goal;
  final bool play;

  @override
  Widget build(BuildContext context) {
    final progress =
        goal <= 0 ? 0.0 : (amount / goal).clamp(0.0, 1.0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: play ? progress : 0),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => SizedBox(
        height: 248,
        width: 170,
        child: CustomPaint(
          painter: _WaterBottlePainter(
            progress: value,
            isDark: context.isDarkMode,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${(progress * 100).round()}%',
                    style: TextStyle(
                        color: context.appText,
                        fontSize: 25,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                const Text('hydrated',
                    style: TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WaterBottlePainter extends CustomPainter {
  const _WaterBottlePainter({required this.progress, required this.isDark});

  final double progress;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Path()
      ..moveTo(size.width * .34, 46)
      ..lineTo(size.width * .34, 66)
      ..cubicTo(
          size.width * .34, 73, size.width * .23, 77, size.width * .19, 92)
      ..cubicTo(size.width * .15, 108, size.width * .15, 132, size.width * .15,
          size.height - 47)
      ..cubicTo(size.width * .15, size.height - 21, size.width * .27,
          size.height - 12, size.width * .5, size.height - 12)
      ..cubicTo(size.width * .73, size.height - 12, size.width * .85,
          size.height - 21, size.width * .85, size.height - 47)
      ..lineTo(size.width * .85, 117)
      ..cubicTo(
          size.width * .85, 89, size.width * .75, 76, size.width * .66, 66)
      ..lineTo(size.width * .66, 46)
      ..close();
    final bodyBounds = body.getBounds();
    final fillTop = bodyBounds.bottom - bodyBounds.height * progress;

    final shadow = Paint()
      ..color = AppColors.cyan.withValues(alpha: isDark ? .13 : .17)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(size.width / 2, size.height - 9),
            width: size.width * .58,
            height: 16),
        shadow);

    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: isDark ? .16 : .8),
            AppColors.blueBackground.withValues(alpha: isDark ? .12 : .52),
            Colors.white.withValues(alpha: isDark ? .06 : .34),
          ],
        ).createShader(bodyBounds),
    );
    canvas.save();
    canvas.clipPath(body);
    final water = Path()
      ..moveTo(bodyBounds.left - 8, fillTop + 3)
      ..quadraticBezierTo(bodyBounds.left + bodyBounds.width * .28, fillTop - 6,
          bodyBounds.left + bodyBounds.width * .53, fillTop + 1)
      ..quadraticBezierTo(bodyBounds.left + bodyBounds.width * .76, fillTop + 7,
          bodyBounds.right + 8, fillTop - 2)
      ..lineTo(bodyBounds.right + 8, bodyBounds.bottom + 8)
      ..lineTo(bodyBounds.left - 8, bodyBounds.bottom + 8)
      ..close();
    canvas.drawPath(
      water,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF7DE8F7).withValues(alpha: .78),
            AppColors.cyan.withValues(alpha: .9),
            AppColors.blue.withValues(alpha: .78),
          ],
        ).createShader(Rect.fromLTRB(
            bodyBounds.left, fillTop, bodyBounds.right, bodyBounds.bottom)),
    );
    final bubblePaint = Paint()..color = Colors.white.withValues(alpha: .48);
    for (final bubble in [
      Offset(size.width * .35, fillTop + 26),
      Offset(size.width * .63, fillTop + 47),
      Offset(size.width * .48, fillTop + 69),
    ]) {
      if (bubble.dy < bodyBounds.bottom - 12) {
        canvas.drawCircle(bubble, 2.4, bubblePaint);
      }
    }
    canvas.drawPath(
      body,
      Paint()
        ..color = Colors.white.withValues(alpha: isDark ? .14 : .36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.restore();

    final neck = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .34, 35, size.width * .32, 32),
      const Radius.circular(11),
    );
    final cap = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .29, 11, size.width * .42, 32),
      const Radius.circular(13),
    );
    final capBounds = cap.outerRect;
    canvas.drawRRect(
      neck,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: isDark ? .16 : .75),
            AppColors.blueBackground.withValues(alpha: isDark ? .14 : .5),
          ],
        ).createShader(neck.outerRect),
    );
    canvas.drawRRect(
      cap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD6F6FA), Color(0xFF9BDCEA)],
        ).createShader(capBounds),
    );
    canvas.drawRRect(
      cap,
      Paint()
        ..color = Colors.white.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(
              size.width * .24, 99, size.width * .06, size.height * .56),
          const Radius.circular(20)),
      Paint()..color = Colors.white.withValues(alpha: isDark ? .12 : .36),
    );
  }

  @override
  bool shouldRepaint(covariant _WaterBottlePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isDark != isDark;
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
