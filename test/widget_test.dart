import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/auth_provider.dart';
import 'package:health_tracker_ui/providers/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/calendar_data_provider.dart';
import 'package:health_tracker_ui/providers/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/health_provider.dart';
import 'package:health_tracker_ui/providers/profile_provider.dart';
import 'package:health_tracker_ui/screens/onboarding_wizard_screen.dart';
import 'package:health_tracker_ui/screens/calendar_screen.dart';
import 'package:health_tracker_ui/theme.dart';
import 'package:health_tracker_ui/widgets/common.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SignedInAuth extends Fake implements AuthProvider {
  @override
  String get email => 'tracker@example.com';
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('onboarding validates personal data before continuing',
      (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          InheritedProvider<AuthProvider>(create: (_) => _SignedInAuth()),
          ChangeNotifierProvider(create: (_) => FeatureSettingsProvider()),
          ChangeNotifierProvider(create: (_) => ProfileProvider()),
          ChangeNotifierProvider(create: (_) => CalendarSettingsProvider()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const OnboardingWizardScreen(),
        ),
      ),
    );

    expect(find.text('STEP 1 OF 6'), findsOneWidget);
    expect(find.text('Let’s get to know you'), findsOneWidget);

    final emailField = find.widgetWithText(TextField, 'tracker@example.com');
    expect(emailField, findsOneWidget);
    expect(tester.widget<TextField>(emailField).readOnly, isTrue);

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('STEP 1 OF 6'), findsOneWidget);
  });

  testWidgets('dark theme reaches shared pages and cards', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(brightness: Brightness.dark),
        home: const AppPage(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: SoftCard(child: Text('Dark card')),
          ),
        ),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF111116));

    final cardContainer = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(SoftCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = cardContainer.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF202027));

    expect(
      Theme.of(tester.element(find.text('Dark card'))).brightness,
      Brightness.dark,
    );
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
