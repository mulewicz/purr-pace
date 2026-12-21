import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/health/health_provider.dart';
import '../../providers/notifications/notification_inbox.dart';
import '../../providers/calendar/calendar_data_provider.dart';
import '../../app/app_routes.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/health/health_storage_status.dart';
import '../../widgets/home/add_to_today_sheet.dart';
import '../../providers/account/profile_provider.dart';
import '../../models/home/home_overview.dart';
import '../../widgets/calendar/work_event_form.dart';
import '../../widgets/calendar/period_log_form.dart';
import '../../widgets/metrics/step_history_panel.dart';
import '../../widgets/home/home_overview_cards.dart';
import '../../widgets/home/home_quick_actions.dart';
import '../../widgets/home/home_goal_progress.dart';
import '../../widgets/home/home_activity_stats.dart';
import '../../widgets/home/home_goal_ring.dart';
export '../account/profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    final profile = context.watch<ProfileProvider>();
    final calendar = context.watch<CalendarDataProvider>();

    final data = health.data;
    final today = DateTime.now();
    final pulseMeasuredAt = health.lastHeartRateMeasuredAt?.toLocal();
    final overview = HomeOverview(
        sleep: health.sleepSummary.asleep,
        events: calendar.workEventsFor(today),
        now: today,
        workoutsToday: calendar.workoutsFor(today).length);

    return AppPage(
      bottomNavigationBar: HealthBottomNav(
        selectedIndex: 0,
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
        padding: const EdgeInsets.fromLTRB(
          22,
          22,
          22,
          10,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HealthStorageStatus(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hello,',
                        style: TextStyle(color: AppColors.muted, fontSize: 13)),
                    Text(profile.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge),
                  ],
                )),
                Image.asset(
                  'assets/cat_home.png',
                  width: 62,
                  height: 46,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
                IconButton(
                  onPressed: () => showAddToTodaySheet(context),
                  icon: const Icon(Icons.add_rounded),
                ),
                IconButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.settings),
                  icon: const Icon(Icons.tune_rounded),
                ),
                const _NotificationBell(),
              ],
            ),
            const SizedBox(height: 24),
            if (health.shouldOfferAppleHealthConnection) ...[
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Apple Health',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(health.syncError ??
                        'Connect to import steps, heart rate and sleep.'),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: health.isSyncing
                          ? null
                          : () => health.connectAppleHealth(),
                      icon: const Icon(Icons.favorite_outline_rounded),
                      label: Text(health.isSyncing
                          ? 'Connecting…'
                          : 'Connect Apple Health'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            SoftCard(
              color: AppColors.ink,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 20,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: HomeSummaryMetric(
                      icon: Icons.local_fire_department_rounded,
                      value: '${data.streakDays}',
                      label: 'Day streak',
                      tint: AppColors.yellow,
                    ),
                  ),
                  Expanded(
                    child: HomeSummaryMetric(
                      icon: Icons.flag_outlined,
                      value: '${health.completedGoals} / 3',
                      label: 'Goals done',
                      tint: AppColors.green,
                    ),
                  ),
                  Expanded(
                    child: HomeSummaryMetric(
                      icon: Icons.bolt_rounded,
                      value: '${data.activeDaysThisWeek} / 7',
                      label: 'Active days',
                      tint: AppColors.cyan,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Steps goal',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 18),
            Center(
              child: HomeStepsGoalRing(
                steps: data.steps,
                goal: data.stepsGoal,
                progress: health.stepsProgress,
              ),
            ),
            const SizedBox(height: 24),
            AnimateOnVisible(
              builder: (context, visible) => HomeActivityStatsCard(
                calories: visible ? data.calories : 0,
                distanceKm: visible ? data.distanceKm : 0.0,
                activeMinutes: visible ? data.activeMinutes : 0,
                floors: visible ? data.floors : 0,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Steps activity',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            const Text(
              'Last 7 days',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            const SoftCard(
              padding: EdgeInsets.fromLTRB(16, 22, 16, 14),
              child: StepHistoryPanel(),
            ),
            const SizedBox(height: 28),
            Text(
              'Daily goals',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            SoftCard(
              child: Column(
                children: [
                  HomeGoalProgressRow(
                    icon: Icons.directions_walk_outlined,
                    title: 'Steps',
                    value: '${data.steps} / ${data.stepsGoal}',
                    progress: health.stepsProgress,
                    tint: AppColors.green,
                  ),
                  const SizedBox(height: 18),
                  HomeGoalProgressRow(
                    icon: Icons.local_fire_department_outlined,
                    title: 'Calories',
                    value: '${data.calories} / ${data.caloriesGoal} kcal',
                    progress: health.caloriesProgress,
                    tint: AppColors.red,
                  ),
                  const SizedBox(height: 18),
                  HomeGoalProgressRow(
                    icon: Icons.water_drop_outlined,
                    title: 'Water',
                    value:
                        '${data.water.toStringAsFixed(2)} / ${data.waterGoal.toStringAsFixed(1)} L',
                    progress: health.waterProgress,
                    tint: AppColors.cyan,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text('Indicators', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            AnimateOnVisible(
              builder: (context, hasBeenVisible) => SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text('Pulse',
                              style: TextStyle(fontWeight: FontWeight.w500)),
                        ),
                        if (health.supportsAppleHealth &&
                            health.appleHealthConnected)
                          IconButton(
                            tooltip: 'Refresh Apple Health',
                            onPressed: health.isSyncing
                                ? null
                                : health.refreshAppleHealth,
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                      ],
                    ),
                    if (pulseMeasuredAt != null)
                      Text(
                        'Measured ${MaterialLocalizations.of(context).formatShortDate(pulseMeasuredAt)} · '
                        '${TimeOfDay.fromDateTime(pulseMeasuredAt).format(context)}',
                        style: const TextStyle(color: AppColors.muted),
                      )
                    else if (health.supportsAppleHealth &&
                        health.appleHealthConnected)
                      Text(
                        health.syncError ??
                            'No recent reading. Check Heart Rate access in Apple Health.',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        health.currentHeartRate == null
                            ? const Text(
                                '—',
                                style: TextStyle(
                                  fontSize: 32,
                                  letterSpacing: -1,
                                ),
                              )
                            : TweenAnimationBuilder<double>(
                                tween: Tween(
                                  begin: 0,
                                  end: hasBeenVisible
                                      ? health.currentHeartRate!.toDouble()
                                      : 0,
                                ),
                                duration: const Duration(milliseconds: 900),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => Text(
                                  '${value.round()}',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    letterSpacing: -1,
                                  ),
                                ),
                              ),
                        const SizedBox(width: 5),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 5),
                          child: Text('bpm',
                              style: TextStyle(color: AppColors.muted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SoftCard(
              onTap: () => Navigator.pushNamed(context, AppRoutes.calories),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Text('Calories burned',
                                  style:
                                      TextStyle(fontWeight: FontWeight.w500)),
                              SizedBox(width: 8),
                              Text('Today',
                                  style: TextStyle(color: AppColors.muted)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${data.calories}',
                              style: const TextStyle(
                                fontSize: 32,
                                letterSpacing: -1,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Padding(
                              padding: EdgeInsets.only(bottom: 5),
                              child: Text('kcal',
                                  style: TextStyle(color: AppColors.muted)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const SizedBox(
                    width: 108,
                    height: 95,
                    child: HomeCalorieRings(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            HomeDailyBriefingCard(
              name: profile.displayName,
              stepsProgress: health.stepsProgress,
              sleepLabel: overview.sleepLabel,
              workoutsToday: overview.workoutsToday,
            ),
            const SizedBox(height: 16),
            HomeReadinessCard(
                stepsProgress: health.stepsProgress,
                sleepLabel: overview.sleepLabel,
                pulse: health.currentHeartRate,
                waterProgress: health.waterProgress),
            const SizedBox(height: 16),
            HomeNextEventCard(
                event: overview.nextEvent,
                onTap: () => Navigator.pushNamed(context, AppRoutes.calendar)),
            const SizedBox(height: 16),
            HomeQuickActions(
              onWater: () {
                health.addWater(.25);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('250 ml of water added')),
                );
              },
              onWorkout: () =>
                  Navigator.pushNamed(context, AppRoutes.workoutStart),
              onSymptoms: () => showCalendarPeriodLogForm(context, today),
              onEvent: () => showCalendarWorkEventForm(context, today),
            ),
            const SizedBox(height: 16),
            HomeDailyRecommendation(
              remainingWaterMl:
                  ((data.waterGoal - data.water).clamp(0.0, data.waterGoal) *
                          1000)
                      .round(),
              stepsRemaining: (data.stepsGoal - data.steps)
                  .clamp(0, data.stepsGoal)
                  .toInt(),
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final unread =
        context.select((NotificationInbox? inbox) => inbox?.hasUnread ?? false);
    return IconButton(
      tooltip: unread ? 'Notifications (unread)' : 'Notifications',
      onPressed: () => Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => const _NotificationsScreen()),
      ),
      icon: Badge(
        isLabelVisible: unread,
        backgroundColor: AppColors.deepRed,
        child: const Icon(Icons.notifications_none_rounded),
      ),
    );
  }
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen();

  @override
  Widget build(BuildContext context) {
    final inbox = context.watch<NotificationInbox?>();
    final entries = inbox?.entries ?? const <InboxEntry>[];
    final labels = MaterialLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.ink,
                    ),
                  ),
                  Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 86),
                        padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: const Color(0xFFEDEBF0)),
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Notifications',
                              style: TextStyle(
                                color: AppColors.ink,
                                fontSize: 24,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (inbox != null && inbox.hasUnread)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: () => inbox.markRead(
                                      entries.map((entry) => entry.id)),
                                  child: const Text('Mark all as read'),
                                ),
                              ),
                            if (entries.isEmpty)
                              const Text(
                                'No notifications yet.',
                                style: TextStyle(color: Color(0xFF645F6A)),
                              ),
                            for (final entry in entries)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                onTap: () => inbox?.markRead([entry.id]),
                                leading: CircleAvatar(
                                  backgroundColor:
                                      AppColors.purple.withValues(alpha: .14),
                                  child: Icon(
                                      switch (entry.kind) {
                                        InboxKind.water =>
                                          Icons.water_drop_outlined,
                                        InboxKind.focus => Icons.timer_outlined,
                                        InboxKind.workout =>
                                          Icons.directions_run_rounded,
                                        InboxKind.event => Icons.event_outlined,
                                      },
                                      color: AppColors.ink,
                                      size: 20),
                                ),
                                title: Text(entry.title,
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    )),
                                subtitle: Text(
                                  '${entry.body} · ${labels.formatShortDate(entry.time)}',
                                  style:
                                      const TextStyle(color: Color(0xFF645F6A)),
                                ),
                                trailing: inbox?.isUnread(entry.id) == true
                                    ? const Icon(Icons.circle,
                                        size: 8, color: AppColors.deepRed)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 0,
                        child: Image.asset(
                          'assets/notifications_cat.png',
                          width: 240,
                          height: 120,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
