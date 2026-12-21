import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _calendarState() => {
      'cycleStart': '2026-03-28',
      'cycleLength': 28,
      'periodLength': 5,
      'workEvents': [],
      'workouts': [],
      'periodLogs': [],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('calendar restores invalid JSON without failing startup', () async {
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': '{broken'});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.isLoading, isFalse);
    expect(data.loadError, isNotNull);
    expect(data.cycleDayFor(DateTime(2026, 10, 29)), inInclusiveRange(1, 28));
  });

  test('calendar rejects zero-length cycles atomically', () async {
    final state = _calendarState()..['cycleLength'] = 0;
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(state)});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.cycleLength, 28);
    expect(data.loadError, isNotNull);
  });

  test('calendar counts calendar days across daylight saving changes',
      () async {
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(_calendarState())});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.ready;
    expect(data.cycleDayFor(DateTime(2026, 3, 30)), 3);
  });

  test('adding an event during startup waits for existing data', () async {
    final state = _calendarState();
    final date = DateTime(2026, 10, 29);
    WorkCalendarEvent event(String id) => WorkCalendarEvent(
        id: id,
        title: id,
        date: date,
        startMinute: 540,
        endMinute: 600,
        reminderMinutes: 15,
        location: '',
        category: 'Work');
    state['workEvents'] = [event('saved').toJson()];
    SharedPreferences.setMockInitialValues(
        {'guest_v1/calendar_feature_data_v1': jsonEncode(state)});
    final data = CalendarDataProvider();
    addTearDown(data.dispose);
    await data.addWorkEvent(event('new'));
    expect(data.workEventsFor(date).map((e) => e.id),
        containsAll(['saved', 'new']));
  });
}
