import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../main.dart';
import '../widgets/calendar/calendar_actions.dart';
import '../widgets/calendar/calendar_day_content.dart';
import '../widgets/calendar/calendar_weather_cards.dart';
import '../widgets/calendar/calendar_sheet.dart';
import '../widgets/calendar/period_log_form.dart';
import '../widgets/calendar/calendar_header.dart';
import '../widgets/calendar/calendar_month_grid.dart';
import '../widgets/calendar/calendar_presentation.dart';
import '../widgets/calendar/cycle_summary_card.dart';
import '../providers/calendar_data_provider.dart';
import '../providers/calendar_settings_provider.dart';
import '../providers/profile_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/storage_retry_notice.dart';
import '../widgets/add_to_today_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _visibleMonth = calendarMonthStart(DateTime.now());
  DateTime _selectedDate = calendarDateOnly(DateTime.now());
  bool _weatherRequested = false;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<CalendarSettingsProvider>();
    final data = context.watch<CalendarDataProvider>();
    final profile = context.watch<ProfileProvider>();
    final visible = settings.visibleCalendars;

    if (settings.selected == CalendarKind.weather &&
        !_weatherRequested &&
        !data.hasWeatherForecast) {
      _weatherRequested = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => data.refreshWeather(),
      );
    }

    if (data.isLoading) {
      return AppPage(
        bottomNavigationBar: HealthBottomNav(
          selectedIndex: 2,
          onHome: () => Navigator.pushNamedAndRemoveUntil(
              context, AppRoutes.home, (_) => false),
          onCenter: () => Navigator.pushNamed(context, AppRoutes.healthMetrics),
        ),
        child: const _CalendarLoadingSkeleton(),
      );
    }

    return AppPage(
      bottomNavigationBar: HealthBottomNav(
        selectedIndex: 2,
        onHome: () => Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.home,
          (_) => false,
        ),
        onCenter: () => Navigator.pushNamed(context, AppRoutes.healthMetrics),
      ),
      child: visible.isEmpty
          ? _NoCalendarModules(
              avatar: profile.selectedAvatar,
              onOpenSettings: () =>
                  Navigator.pushNamed(context, AppRoutes.settings),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StorageRetryNotice(
                      error: data.loadError, onRetry: data.retryLoad),
                  StorageRetryNotice(
                      error: settings.storageError,
                      onRetry: settings.retryStorage),
                  CalendarHeader(
                    avatar: profile.selectedAvatar,
                    name: profile.displayName,
                    onAdd: () => showAddToTodaySheet(context),
                    onSettings: () =>
                        Navigator.pushNamed(context, AppRoutes.settings),
                  ),
                  const SizedBox(height: 20),
                  _CalendarSelector(
                    selected: settings.selected,
                    visibleCalendars: visible,
                    onChanged: (kind) async {
                      final saved = await runStorageAction(
                          context, () => settings.select(kind));
                      if (saved && kind == CalendarKind.weather) {
                        await data.refreshWeather();
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  _ModeOverview(
                    kind: settings.selected,
                    date: _selectedDate,
                    data: data,
                    onAdd: () => openCalendarModeAction(
                        context, settings.selected, _selectedDate),
                  ),
                  const SizedBox(height: 16),
                  CalendarMonthGrid(
                    month: _visibleMonth,
                    selectedDate: _selectedDate,
                    kind: settings.selected,
                    data: data,
                    onPrevious: () => setState(() {
                      _visibleMonth =
                          DateTime(_visibleMonth.year, _visibleMonth.month - 1);
                    }),
                    onNext: () => setState(() {
                      _visibleMonth =
                          DateTime(_visibleMonth.year, _visibleMonth.month + 1);
                    }),
                    onSelect: (date) => setState(() => _selectedDate = date),
                    onExpand: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FullScreenCalendarScreen(
                          initialMonth: _visibleMonth,
                          initialDate: _selectedDate,
                          kind: settings.selected,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  CalendarSelectedDateHeader(
                      date: _selectedDate, kind: settings.selected),
                  const SizedBox(height: 12),
                  CalendarDayContent(
                      kind: settings.selected, date: _selectedDate),
                ],
              ),
            ),
    );
  }
}

class _CalendarSelector extends StatelessWidget {
  const _CalendarSelector({
    required this.selected,
    required this.visibleCalendars,
    required this.onChanged,
  });

  final CalendarKind selected;
  final List<CalendarKind> visibleCalendars;
  final ValueChanged<CalendarKind> onChanged;

  @override
  Widget build(BuildContext context) {
    final background = calendarModeBackground(selected);
    final accent = calendarModeAccent(selected);
    final text = calendarModeText(selected);
    return InkWell(
      onTap: () =>
          _showModePicker(context, visibleCalendars, selected, onChanged),
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(26),
          boxShadow: const [
            BoxShadow(
                color: Color(0x12000000), blurRadius: 18, offset: Offset(0, 9)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: selected == CalendarKind.work
                    ? Colors.white12
                    : Colors.white.withValues(alpha: .58),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(selected.icon, color: accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Calendar mode',
                      style: TextStyle(
                        color: selected == CalendarKind.work
                            ? Colors.white60
                            : AppColors.muted,
                        fontSize: 11,
                      )),
                  const SizedBox(height: 3),
                  Text(selected.title,
                      style: TextStyle(
                          color: text,
                          fontSize: 20,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: text),
          ],
        ),
      ),
    );
  }
}

class _ModeOverview extends StatelessWidget {
  const _ModeOverview({
    required this.kind,
    required this.date,
    required this.data,
    required this.onAdd,
  });

  final CalendarKind kind;
  final DateTime date;
  final CalendarDataProvider data;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    switch (kind) {
      case CalendarKind.work:
        final events = data.workEventsFor(date);
        return _ModeActionCard(
          icon: Icons.add_task_rounded,
          tint: AppColors.ink,
          title: events.isEmpty
              ? 'Plan your day'
              : '${events.length} plans for this day',
          subtitle: 'Lectures, deadlines, meetings and focus blocks.',
          actionLabel: 'Add event',
          onAction: onAdd,
        );
      case CalendarKind.period:
        final today = DateTime.now();
        final cycleDay = data.cycleDayFor(today);
        final untilNext = data.cycleLength - cycleDay;
        return CycleSummaryCard(
          cycleDay: cycleDay,
          daysUntilNext: untilNext < 0 ? 0 : untilNext,
          expectedDate: data.expectedPeriodDate,
          cycleLength: data.cycleLength,
          periodLength: data.periodLength,
          onLog: () => showCalendarPeriodLogForm(context, today),
          onCycleStart: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: data.cycleStart,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null && context.mounted) {
              await runStorageAction(context, () => data.setCycleStart(picked));
            }
          },
        );
      case CalendarKind.sport:
        final workouts = data.workoutsFor(date);
        return _ModeActionCard(
          icon: Icons.directions_run_rounded,
          tint: AppColors.green,
          title: workouts.isEmpty
              ? 'Make today active'
              : '${workouts.length} workout${workouts.length == 1 ? '' : 's'} logged',
          subtitle: 'Start a live workout or add one to your activity history.',
          actionLabel: 'Start workout',
          onAction: () => Navigator.pushNamed(context, AppRoutes.workoutStart),
        );
      case CalendarKind.weather:
        final weather = data.weatherFor(date);
        return CalendarWeatherSummaryCard(
          weather: weather,
          isLoading: data.isWeatherLoading,
          error: data.weatherError,
          onRefresh: data.refreshWeather,
        );
    }
  }
}

class _ModeActionCard extends StatelessWidget {
  const _ModeActionCard({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: tint),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(subtitle,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class FullScreenCalendarScreen extends StatefulWidget {
  const FullScreenCalendarScreen({
    required this.initialMonth,
    required this.initialDate,
    required this.kind,
    super.key,
  });

  final DateTime initialMonth;
  final DateTime initialDate;
  final CalendarKind kind;

  @override
  State<FullScreenCalendarScreen> createState() =>
      _FullScreenCalendarScreenState();
}

class _FullScreenCalendarScreenState extends State<FullScreenCalendarScreen> {
  late DateTime _month = widget.initialMonth;
  late DateTime _selectedDate = widget.initialDate;

  @override
  Widget build(BuildContext context) {
    final data = context.watch<CalendarDataProvider>();
    final days = calendarMonthDays(_month);
    final text = Theme.of(context).colorScheme.onSurface;
    final muted = Theme.of(context).hintColor;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.chevron_left_rounded, size: 30),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Today',
                    onPressed: () => setState(() {
                      _month = calendarMonthStart(DateTime.now());
                      _selectedDate = calendarDateOnly(DateTime.now());
                    }),
                    icon: const Icon(Icons.today_outlined),
                  ),
                  IconButton(
                    onPressed: () => openCalendarModeAction(
                        context, widget.kind, _selectedDate),
                    icon: const Icon(Icons.add_rounded, size: 28),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month - 1)),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      calendarMonthLabel(_month),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => setState(
                        () => _month = DateTime(_month.year, _month.month + 1)),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
              child: Row(
                children: [
                  for (final day in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                    Expanded(
                      child: Center(
                        child: Text(day,
                            style: const TextStyle(
                                color: AppColors.muted,
                                fontWeight: FontWeight.w600)),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
                physics: const NeverScrollableScrollPhysics(),
                itemCount: days.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 5,
                  childAspectRatio: .78,
                ),
                itemBuilder: (context, index) {
                  final date = days[index];
                  if (date == null) return const SizedBox();
                  return CalendarDayCell(
                    date: date,
                    kind: widget.kind,
                    data: data,
                    selected: sameCalendarDay(date, _selectedDate),
                    today: sameCalendarDay(date, DateTime.now()),
                    textColor: text,
                    mutedColor: muted,
                    onTap: () => setState(() => _selectedDate = date),
                  );
                },
              ),
            ),
            Container(height: 1, color: context.appLine),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                child:
                    CalendarDayContent(kind: widget.kind, date: _selectedDate),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalendarLoadingSkeleton extends StatelessWidget {
  const _CalendarLoadingSkeleton();

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(22, 16, 22, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SkeletonBox(width: 48, height: 48, radius: 24),
                SizedBox(width: 12),
                Expanded(child: SkeletonBox(height: 24, radius: 10)),
                SizedBox(width: 12),
                SkeletonBox(width: 42, height: 42, radius: 21),
              ],
            ),
            SizedBox(height: 24),
            SkeletonBox(height: 52, radius: 18),
            SizedBox(height: 20),
            SkeletonBox(width: 190, height: 26, radius: 10),
            SizedBox(height: 14),
            SkeletonBox(height: 330, radius: 26),
            SizedBox(height: 20),
            SkeletonBox(width: 140, height: 22, radius: 10),
            SizedBox(height: 12),
            SkeletonBox(height: 120, radius: 22),
          ],
        ),
      );
}

class _NoCalendarModules extends StatelessWidget {
  const _NoCalendarModules(
      {required this.avatar, required this.onOpenSettings});
  final String avatar;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                  color: context.appElevatedCard, shape: BoxShape.circle),
              child: const Icon(Icons.calendar_month_outlined,
                  color: AppColors.muted, size: 42),
            ),
            const SizedBox(height: 18),
            Text('Your planner is ready',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 7),
            const Text(
                'Enable one or more calendar modules in Settings to start planning.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 20),
            PrimaryButton(label: 'Open settings', onPressed: onOpenSettings),
            const Spacer(),
          ],
        ),
      );
}

void _showModePicker(BuildContext context, List<CalendarKind> kinds,
    CalendarKind selected, ValueChanged<CalendarKind> onChanged) {
  showCalendarSheet(
    context,
    title: 'Choose calendar mode',
    subtitle: 'Each calendar has its own tools and insights.',
    builder: (sheetContext) => Column(children: [
      for (final kind in kinds)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: InkWell(
            onTap: () {
              onChanged(kind);
              Navigator.pop(sheetContext);
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: calendarModeBackground(kind),
                  borderRadius: BorderRadius.circular(18),
                  border: kind == selected
                      ? Border.all(color: calendarModeAccent(kind), width: 2)
                      : null),
              child: Row(children: [
                Icon(kind.icon, color: calendarModeAccent(kind)),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(kind.title,
                        style: TextStyle(
                            color: calendarModeText(kind),
                            fontWeight: FontWeight.w600))),
                if (kind == selected)
                  Icon(Icons.check_circle_rounded,
                      color: calendarModeAccent(kind))
              ]),
            ),
          ),
        ),
    ]),
  );
}
