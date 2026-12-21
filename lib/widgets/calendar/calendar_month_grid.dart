import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../providers/calendar/calendar_data_provider.dart';
import '../../providers/settings/calendar_settings_provider.dart';
import '../../app/theme.dart';
import 'calendar_presentation.dart';

class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
    super.key,
    required this.month,
    required this.selectedDate,
    required this.kind,
    required this.data,
    required this.onPrevious,
    required this.onNext,
    required this.onSelect,
    required this.onExpand,
  });

  final DateTime month;
  final DateTime selectedDate;
  final CalendarKind kind;
  final CalendarDataProvider data;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final days = calendarMonthDays(month);
    final text = calendarModeText(kind);
    final muted = calendarModeMuted(kind);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: calendarModeBackground(kind),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                  tooltip: 'Previous month',
                  onPressed: onPrevious,
                  icon: Icon(Icons.chevron_left_rounded, color: text)),
              Expanded(
                child: Center(
                  child: Text(calendarMonthLabel(month),
                      style:
                          TextStyle(color: text, fontWeight: FontWeight.w600)),
                ),
              ),
              IconButton(
                tooltip: 'Open full-screen calendar',
                onPressed: onExpand,
                icon: Icon(Icons.open_in_full_rounded, color: text, size: 19),
              ),
              IconButton(
                  tooltip: 'Next month',
                  onPressed: onNext,
                  icon: Icon(Icons.chevron_right_rounded, color: text)),
            ],
          ),
          const SizedBox(height: 6),
          const Row(
            children: [
              _Weekday('S'),
              _Weekday('M'),
              _Weekday('T'),
              _Weekday('W'),
              _Weekday('T'),
              _Weekday('F'),
              _Weekday('S'),
            ],
          ),
          const SizedBox(height: 5),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: days.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              childAspectRatio: .87,
            ),
            itemBuilder: (context, index) {
              final date = days[index];
              if (date == null) return const SizedBox();
              final isSelected = sameCalendarDay(date, selectedDate);
              final isToday = sameCalendarDay(date, DateTime.now());
              return CalendarDayCell(
                date: date,
                kind: kind,
                data: data,
                selected: isSelected,
                today: isToday,
                textColor: text,
                mutedColor: muted,
                onTap: () => onSelect(date),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Weekday extends StatelessWidget {
  const _Weekday(this.value);
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Center(
          child: Text(value,
              style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w600)),
        ),
      );
}

class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.date,
    required this.kind,
    required this.data,
    required this.selected,
    required this.today,
    required this.textColor,
    required this.mutedColor,
    required this.onTap,
  });

  final DateTime date;
  final CalendarKind kind;
  final CalendarDataProvider data;
  final bool selected;
  final bool today;
  final Color textColor;
  final Color mutedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final marker = _markerFor(kind, date, data);
    final period = kind == CalendarKind.period;
    final bleeding = period && (data.periodLogFor(date)?.hasBleeding ?? false);
    final periodRange = period && data.isForecastPeriodDay(date);
    const rose = Color(0xFFF3A7BC);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: bleeding
              ? rose
              : selected && !period
                  ? calendarModeAccent(kind)
                  : Colors.transparent,
          border: period && selected
              ? Border.all(color: const Color(0xFF704369), width: 2)
              : periodRange
                  ? Border.all(color: rose)
                  : today && !selected
                      ? Border.all(color: calendarModeAccent(kind))
                      : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('${date.day}',
                style: TextStyle(
                  color: bleeding
                      ? AppColors.ink
                      : selected && !period
                          ? calendarSelectedText(kind)
                          : textColor,
                  fontSize: 13,
                  fontWeight:
                      selected || today ? FontWeight.w700 : FontWeight.w500,
                )),
            const SizedBox(height: 3),
            marker ??
                SizedBox(
                    height: 4,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(2)))),
          ],
        ),
      ),
    );
  }

  Widget? _markerFor(
      CalendarKind kind, DateTime date, CalendarDataProvider data) {
    switch (kind) {
      case CalendarKind.work:
        final count = data.workEventsFor(date).length;
        return count == 0
            ? null
            : _DotMarker(
                color: selected ? calendarSelectedText(kind) : Colors.white,
                count: count);
      case CalendarKind.period:
        final log = data.periodLogFor(date);
        return log == null || log.symptoms.isEmpty
            ? null
            : const _DotMarker(color: Color(0xFF704369), count: 1);
      case CalendarKind.sport:
        final count = data.workoutsFor(date).length;
        return count == 0
            ? null
            : _DotMarker(
                color: selected ? calendarSelectedText(kind) : AppColors.green,
                count: count);
      case CalendarKind.weather:
        final icon = data.weatherFor(date)?.icon;
        if (icon == null) return null;
        return Icon(icon,
            color: selected ? calendarSelectedText(kind) : AppColors.blue,
            size: 13);
    }
  }
}

class _DotMarker extends StatelessWidget {
  const _DotMarker({required this.color, required this.count});
  final Color color;
  final int count;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 4,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(
              math.min(count, 3),
              (_) => Container(
                    width: 4,
                    height: 4,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  )),
        ),
      );
}
