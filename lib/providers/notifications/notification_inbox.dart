import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../repositories/account_local_store.dart';
import '../settings/app_settings_provider.dart';
import '../calendar/calendar_data_provider.dart';
import '../focus/focus_provider.dart';
import '../health/health_provider.dart';

enum InboxKind { water, focus, workout, event }

typedef InboxEntry = ({
  String id,
  InboxKind kind,
  String title,
  String body,
  DateTime time,
});

class NotificationInbox extends ChangeNotifier {
  NotificationInbox({
    required AccountLocalStore store,
    required this.settings,
    required this.health,
    required this.focus,
    required this.calendar,
    required this.visualisation,
  }) : _store = store {
    for (final source in _sources) {
      source.addListener(_scheduleRefresh);
    }
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
    _ready = _restore();
  }

  final AccountLocalStore _store;
  final AppSettingsProvider settings;
  final HealthProvider health;
  final FocusProvider focus;
  final CalendarDataProvider calendar;
  final bool visualisation;
  static const _readKey = 'notification_read_ids_v1';
  final _read = <String>{};
  List<InboxEntry> entries = const [];
  late final Timer _timer;
  late final Future<void> _ready;
  bool _disposed = false;
  bool _refreshQueued = false;

  List<ChangeNotifier> get _sources => [settings, health, focus, calendar];

  bool isUnread(String id) => !_read.contains(id);
  bool get hasUnread => entries.any((entry) => isUnread(entry.id));

  Future<void> _restore() async {
    try {
      final saved = await _store.readStringList(_readKey);
      _read.addAll(saved ?? const []);
    } catch (error) {
      debugPrint('Could not read notification status: ${error.runtimeType}');
    }
    _refresh();
  }

  Future<void> markRead(Iterable<String> ids) async {
    await _ready;
    if (_disposed) return;
    final added = ids.where(isUnread).toSet();
    if (added.isEmpty) return;
    _read.addAll(added);
    notifyListeners();
    try {
      await _store.writeStringList(_readKey, _read.toList());
    } catch (error) {
      debugPrint('Could not save notification status: ${error.runtimeType}');
    }
  }

  void _scheduleRefresh() {
    if (_refreshQueued || _disposed) return;
    _refreshQueued = true;
    scheduleMicrotask(() {
      _refreshQueued = false;
      _refresh();
    });
  }

  void _refresh() {
    if (_disposed) return;
    final now = DateTime.now();
    final next = settings.notificationsEnabled
        ? (visualisation ? _demo(now) : _current(now))
        : <InboxEntry>[];
    next.sort((a, b) => b.time.compareTo(a.time));
    if (listEquals(entries, next)) return;
    entries = List.unmodifiable(next);
    notifyListeners();
  }

  List<InboxEntry> _current(DateTime now) {
    final today = calendarDateOnly(now);
    final since = DateTime(today.year, today.month, today.day - 6);
    final result = <InboxEntry>[];
    final dayWorkouts = [
      for (var i = 0; i < 7; i++)
        ...calendar
            .workoutsFor(DateTime(today.year, today.month, today.day - i)),
    ];
    for (final workout in dayWorkouts) {
      result.add((
        id: 'workout:${workout.id}',
        kind: InboxKind.workout,
        title: 'Workout saved',
        body: '${workout.type} · ${workout.durationMinutes} min',
        time: workout.tracking?.startedAt
                .add(Duration(seconds: workout.tracking!.totalSeconds)) ??
            workout.date,
      ));
    }

    final study = focus.focusSessions
        .where((session) => session.completed && session.focusAreaId == 'study')
        .toList()
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    var total = 0;
    var stage = 1;
    for (final session in study) {
      total += session.durationMinutes;
      final time =
          session.startedAt.add(Duration(minutes: session.durationMinutes));
      while (stage <= 10 && total >= 15 * stage * (stage + 1)) {
        if (!time.isBefore(since)) {
          final minutes = stage * 30;
          result.add((
            id: 'study-badge:$stage',
            kind: InboxKind.focus,
            title: 'Focus badge unlocked',
            body: 'You earned the $minutes min Study badge.',
            time: time,
          ));
        }
        stage++;
      }
    }

    for (final event in calendar.workEventsFor(today)) {
      if (event.reminderMinutes <= 0) continue;
      final start =
          DateTime(today.year, today.month, today.day, 0, event.startMinute);
      final due = start.subtract(Duration(minutes: event.reminderMinutes));
      final end =
          DateTime(today.year, today.month, today.day, 0, event.endMinute);
      if (now.isBefore(due) || !now.isBefore(end)) continue;
      final hour = start.hour.toString().padLeft(2, '0');
      final minute = start.minute.toString().padLeft(2, '0');
      result.add((
        id: 'event:${event.id}:${start.millisecondsSinceEpoch}',
        kind: InboxKind.event,
        title: event.title,
        body: event.location.isEmpty
            ? '$hour:$minute'
            : '$hour:$minute · ${event.location}',
        time: due,
      ));
    }

    final data = health.data;
    final interval = health.hydrationReminderMinutes;
    final lastDrink = health.waterHistory.firstOrNull?.recordedAt ??
        DateTime(today.year, today.month, today.day, 8);
    final elapsed = now.difference(lastDrink).inMinutes;
    if (health.hydrationRemindersEnabled &&
        data.water < data.waterGoal &&
        interval > 0 &&
        elapsed >= interval) {
      final time =
          lastDrink.add(Duration(minutes: elapsed ~/ interval * interval));
      result.add((
        id: 'water:${time.millisecondsSinceEpoch}',
        kind: InboxKind.water,
        title: 'Hydration reminder',
        body:
            '${((data.waterGoal - data.water) * 1000).round()} ml left to reach your daily goal.',
        time: time,
      ));
    }
    return result;
  }

  List<InboxEntry> _demo(DateTime now) {
    final today = calendarDateOnly(now);
    final time = DateTime(today.year, today.month, today.day, 8);
    return [
      (
        id: 'demo-water',
        kind: InboxKind.water,
        title: 'Hydration reminder',
        body: '750 ml left to reach your daily goal.',
        time: time
      ),
      (
        id: 'demo-focus',
        kind: InboxKind.focus,
        title: 'Focus badge unlocked',
        body: 'You earned the 5 H Study badge.',
        time: time.subtract(const Duration(minutes: 15))
      ),
      (
        id: 'demo-workout',
        kind: InboxKind.workout,
        title: 'Workout saved',
        body: 'Your run is in the Sport calendar.',
        time: time.subtract(const Duration(minutes: 30))
      ),
      (
        id: 'demo-event',
        kind: InboxKind.event,
        title: 'Study session',
        body: 'Library · 10:00',
        time: time.subtract(const Duration(minutes: 45))
      ),
    ];
  }

  @override
  void dispose() {
    _disposed = true;
    _timer.cancel();
    for (final source in _sources) {
      source.removeListener(_scheduleRefresh);
    }
    super.dispose();
  }
}
