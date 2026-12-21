part of 'workout_screens.dart';

class WorkoutCompleteScreen extends StatelessWidget {
  const WorkoutCompleteScreen({super.key});

  Future<void> _openSportCalendar(BuildContext context) async {
    final calendars = context.read<CalendarSettingsProvider>();
    try {
      if (!calendars.isEnabled(CalendarKind.sport)) {
        await calendars.setEnabled(CalendarKind.sport, true);
      }
      await calendars.select(CalendarKind.sport);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not switch calendar mode.')),
      );
      return;
    }
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.calendar, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final workout = args is WorkoutCalendarEvent ? args : null;
    final calendar = context.watch<CalendarDataProvider>();
    final health = context.watch<HealthProvider>();
    return AppPage(
      backgroundColor: Colors.white,
      child: Theme(
        data: buildAppTheme(),
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const _WorkoutCat('complete', size: 150),
            const Text('Workout complete',
                textAlign: TextAlign.center, style: _workoutHeading),
            if (workout != null) ...[
              const SizedBox(height: 8),
              Text('${workout.type} · Saved to Sport calendar',
                  textAlign: TextAlign.center),
              const SizedBox(height: 20),
              WorkoutTrackingDetails(workout: workout, health: health),
              if (health.appleHealthConnected || health.healthySyncConnected)
                TextButton.icon(
                  onPressed: health.isSyncing || health.isRefreshingHealthySync
                      ? null
                      : () async {
                          if (health.healthySyncConnected) {
                            await health.refreshHealthySync(reportErrors: true);
                          } else {
                            await health.refreshAppleHealth();
                          }
                        },
                  icon: const Icon(Icons.sync),
                  label: const Text('Refresh health measurements'),
                ),
              if (workout.tracking?.hasGpsDistance == true &&
                  !calendar.hasLongerTrackedWorkout(workout))
                const ListTile(
                  leading: Icon(Icons.emoji_events_outlined),
                  title: Text('Longest recorded distance for this activity'),
                ),
              if (workout.type == 'Running' &&
                  (workout.tracking?.splits.length ?? 0) >= 5 &&
                  !calendar.hasFasterTrackedFiveK(workout))
                const ListTile(
                  leading: Icon(Icons.timer_outlined),
                  title: Text('Fastest recorded first 5 km'),
                ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => _openSportCalendar(context),
              child: const Text('View Sport calendar'),
            ),
            TextButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                  context, AppRoutes.home, (_) => false),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
