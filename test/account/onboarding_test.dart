import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/account/auth_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/settings/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/screens/account/onboarding_wizard_screen.dart';
import 'package:health_tracker_ui/app/theme.dart';
import 'package:material_ui/material_ui.dart';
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
}
