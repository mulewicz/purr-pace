import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/calendar/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/health/health_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/screens/calendar/calendar_screen.dart';
import 'package:health_tracker_ui/app/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('calendar data persists work events and produces weather insight',
      () async {
    final provider = CalendarDataProvider();
    await provider.ready;
    final date = DateTime(2026, 8, 28);
    final event = WorkCalendarEvent(
      id: 'test-event',
      title: 'Project review',
      date: DateTime(2026, 8, 28),
      startMinute: 540,
      endMinute: 600,
      reminderMinutes: 15,
      location: 'Studio',
      category: 'Meeting',
    );

    await provider.addWorkEvent(event);

    expect(provider.workEventsFor(date).any((item) => item.id == event.id),
        isTrue);
    expect(provider.weatherFor(date), isNull);
    expect(provider.cycleDayFor(date), inInclusiveRange(1, 28));
  });

  testWidgets('sport calendar renders its live planner', (tester) async {
    final calendarData = CalendarDataProvider();
    await calendarData.ready;
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => HealthProvider()),
          ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ChangeNotifierProvider(create: (_) => CalendarSettingsProvider()),
          ChangeNotifierProvider.value(value: calendarData),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const CalendarScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sport'), findsOneWidget);
    expect(find.textContaining('workout'), findsWidgets);
  });
}
