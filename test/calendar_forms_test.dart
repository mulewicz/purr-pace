import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/calendar_data_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/widgets/calendar/calendar_entry_details.dart';
import 'package:health_tracker_ui/widgets/calendar/period_log_form.dart';
import 'package:health_tracker_ui/widgets/calendar/work_event_form.dart';
import 'package:health_tracker_ui/widgets/calendar/workout_form.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store extends AccountLocalStore {
  _Store() : super(userId: 'calendar-forms');
  bool failWrite = false;
  Completer<void>? gate;
  int attempts = 0;
  @override
  Future<void> writeStrings(Map<String, String> values) async {
    attempts++;
    if (failWrite) throw StateError('Write failed');
    final pending = gate;
    if (pending != null) await pending.future;
    await super.writeStrings(values);
  }
}

final _date = DateTime(2026, 10, 15);
WorkCalendarEvent _event() => WorkCalendarEvent(
    id: 'original',
    title: 'Lecture',
    date: _date,
    startMinute: 540,
    endMinute: 600,
    reminderMinutes: 15,
    location: 'Room 1',
    category: 'Lecture');
WorkoutCalendarEvent _workout() => WorkoutCalendarEvent(
    id: 'run',
    date: _date,
    type: 'Running',
    durationMinutes: 30,
    distanceKm: 5,
    calories: 200,
    intensity: 'Moderate',
    notes: 'Morning');
Finder _field(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label);

Future<GlobalKey<NavigatorState>> _open(WidgetTester tester,
    CalendarDataProvider data, void Function(BuildContext) open) async {
  await tester.binding.setSurfaceSize(const Size(430, 932));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  addTearDown(data.dispose);
  await data.ready;
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(ChangeNotifierProvider.value(
      value: data,
      child: MaterialApp(
          navigatorKey: navigator,
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (context) => Scaffold(
                                    appBar: AppBar(
                                        title: const Text('Calendar page')),
                                    body: TextButton(
                                        onPressed: () => open(context),
                                        child: const Text('Open')),
                                  ))),
                      child: const Text('Go')))))));
  await tester.tap(find.text('Go'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return navigator;
}

Future<void> _save(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('work form validates title and retains input after a failed save',
      (tester) async {
    final store = _Store()..failWrite = true;
    final data = CalendarDataProvider(store: store);
    await _open(
        tester, data, (context) => showCalendarWorkEventForm(context, _date));
    await _save(tester, 'Add event');
    expect(find.text('Enter a title'), findsOneWidget);
    expect(store.attempts, 0);
    await tester.enterText(_field('Title'), 'Study group');
    await _save(tester, 'Add event');
    expect(data.workEventsFor(_date), isEmpty);
    expect(find.text('Study group'), findsOneWidget);
    expect(find.text('Add work event'), findsOneWidget);
    store.failWrite = false;
    await _save(tester, 'Add event');
    expect(data.workEventsFor(_date).single.title, 'Study group');
    expect(find.text('Add work event'), findsNothing);
    expect(find.text('Calendar page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing from event details updates the original record',
      (tester) async {
    final data = CalendarDataProvider(store: _Store());
    await data.ready;
    await data.addWorkEvent(_event());
    await _open(tester, data,
        (context) => showCalendarWorkEventDetail(context, _event()));
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit work event'), findsOneWidget);
    await tester.enterText(_field('Title'), 'Updated lecture');
    await _save(tester, 'Save changes');
    final saved = data.workEventsFor(_date).single;
    expect(saved.id, 'original');
    expect(saved.title, 'Updated lecture');
    expect(saved.location, 'Room 1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('cycle form preserves existing fields and retries a failed save',
      (tester) async {
    final store = _Store()..failWrite = true;
    final data = CalendarDataProvider(store: store);
    final original = PeriodLog(
        date: _date,
        symptoms: ['Headache'],
        mood: 'Low',
        cramps: 2,
        flow: 'Light',
        energy: 4,
        notes: 'Old note');
    await _open(
        tester,
        data,
        (context) =>
            showCalendarPeriodLogForm(context, _date, existing: original));
    await tester.ensureVisible(_field('Notes (optional)'));
    await tester.enterText(_field('Notes (optional)'), 'Updated note');
    await _save(tester, 'Save cycle log');
    expect(data.periodLogFor(_date), isNull);
    expect(find.text('Updated note'), findsOneWidget);
    store.failWrite = false;
    await _save(tester, 'Save cycle log');
    final saved = data.periodLogFor(_date)!;
    expect(saved.symptoms, ['Headache']);
    expect([saved.mood, saved.flow, saved.cramps, saved.energy, saved.notes],
        ['Low', 'Light', 2, 4, 'Updated note']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'workout form rejects zero minutes and saves valid input on retry',
      (tester) async {
    final store = _Store()..failWrite = true;
    final data = CalendarDataProvider(store: store);
    await _open(
        tester, data, (context) => showCalendarWorkoutForm(context, _date));
    await tester.enterText(_field('Minutes'), '0');
    await _save(tester, 'Save workout');
    expect(find.text('Enter more than 0'), findsOneWidget);
    expect(store.attempts, 0);
    await tester.enterText(_field('Minutes'), '45');
    await tester.enterText(_field('Distance km'), '5.5');
    await _save(tester, 'Save workout');
    expect(data.workoutsFor(_date), isEmpty);
    expect(find.text('Log workout'), findsOneWidget);
    store.failWrite = false;
    await _save(tester, 'Save workout');
    final saved = data.workoutsFor(_date).single;
    expect(saved.durationMinutes, 45);
    expect(saved.distanceKm, 5.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('workout form rejects integers outside the supported range',
      (tester) async {
    final store = _Store();
    final data = CalendarDataProvider(store: store);
    await _open(
        tester, data, (context) => showCalendarWorkoutForm(context, _date));
    await tester.enterText(_field('Minutes'), '999999999999999999999999999999');
    await _save(tester, 'Save workout');
    expect(find.text('Enter a valid number'), findsOneWidget);
    expect(store.attempts, 0);
    expect(tester.takeException(), isNull);
  });

  for (final mode in ['work', 'cycle', 'workout']) {
    void open(BuildContext context) {
      switch (mode) {
        case 'work':
          showCalendarWorkEventForm(context, _date);
        case 'cycle':
          showCalendarPeriodLogForm(context, _date);
        case 'workout':
          showCalendarWorkoutForm(context, _date);
      }
    }

    final label = {
      'work': 'Add event',
      'cycle': 'Save cycle log',
      'workout': 'Save workout'
    }[mode]!;
    testWidgets(
        '$mode ignores double submission and a late save cannot pop the page',
        (tester) async {
      final gate = Completer<void>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      final store = _Store()..gate = gate;
      final data = CalendarDataProvider(store: store);
      final navigator = await _open(tester, data, open);
      if (mode == 'work') await tester.enterText(_field('Title'), 'Study');
      await _save(tester, label);
      await _save(tester, label);
      expect(store.attempts, 1);
      // Dismiss the sheet manually before its pending save finishes.
      navigator.currentState!.pop();
      if (mode == 'work') {
        // The route is still mounted during its exit animation.
        await tester.pump(const Duration(milliseconds: 10));
      } else {
        await tester.pumpAndSettle();
      }
      gate.complete();
      await data.flush();
      await tester.pumpAndSettle();
      expect(find.text('Calendar page'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$mode stays within the available height above the keyboard',
        (tester) async {
      final data = CalendarDataProvider(store: _Store());
      await _open(tester, data, open);
      tester.view.viewInsets =
          FakeViewPadding(bottom: 300 * tester.view.devicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(find.text(label)).dy, lessThan(632));
      expect(tester.takeException(), isNull);
    });
  }

  for (final workout in [false, true]) {
    testWidgets(
        '${workout ? 'workout' : 'event'} delete retries safely and cannot pop a page after dismissal',
        (tester) async {
      final store = _Store();
      final data = CalendarDataProvider(store: store);
      await data.ready;
      if (workout) {
        await data.addWorkout(_workout());
      } else {
        await data.addWorkEvent(_event());
      }
      store.failWrite = true;
      final navigator = await _open(
          tester,
          data,
          (context) => workout
              ? showCalendarWorkoutSummary(context, _workout())
              : showCalendarWorkEventDetail(context, _event()));
      final delete = workout
          ? find.text('Delete workout')
          : find.byTooltip('Delete event');
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(
          workout
              ? data.workoutsFor(_date).length
              : data.workEventsFor(_date).length,
          1);
      expect(delete, findsOneWidget);
      store.failWrite = false;
      final gate = Completer<void>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      store.gate = gate;
      await tester.tap(delete);
      await tester.pump();
      await tester.tap(delete);
      await tester.pump();
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      gate.complete();
      await data.flush();
      await tester.pumpAndSettle();
      expect(workout ? data.workoutsFor(_date) : data.workEventsFor(_date),
          isEmpty);
      expect(find.text('Calendar page'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(store.attempts,
          3); // Initial record, failed delete, successful delete.
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'opening a workout from a future calendar day keeps the date picker valid',
      (tester) async {
    final data = CalendarDataProvider(store: _Store());
    await _open(
        tester,
        data,
        (context) => showCalendarWorkoutForm(
            context, DateTime.now().add(const Duration(days: 90))));
    await tester.tap(find.text('Date'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Log workout'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final year in [2019, 2100, 2110]) {
    testWidgets(
        'editing a $year event preserves its custom category and reminder',
        (tester) async {
      final date = DateTime(year, 2, 15);
      final event = WorkCalendarEvent(
          id: 'custom',
          title: 'Workshop',
          date: date,
          startMinute: 540,
          endMinute: 600,
          reminderMinutes: 23,
          location: 'Room 2',
          category: 'Workshop');
      final data = CalendarDataProvider(store: _Store());
      await data.ready;
      await data.addWorkEvent(event);
      await _open(
          tester,
          data,
          (context) =>
              showCalendarWorkEventForm(context, date, existing: event));
      await tester.tap(find.text('Date'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await _save(tester, 'Save changes');
      final saved = data.workEventsFor(date).single;
      expect(saved.category, 'Workshop');
      expect(saved.reminderMinutes, 23);
      expect(tester.takeException(), isNull);
    });
  }
}
