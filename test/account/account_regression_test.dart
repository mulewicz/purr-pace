import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/settings/app_settings_provider.dart';
import 'package:health_tracker_ui/providers/account/auth_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/settings/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/screens/account/app_gateway.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Auth extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>.broadcast();
  @override
  Stream<User?> authStateChanges() => changes.stream;
}

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  String get email => '$uid@example.com';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('settings reload and persist separately for each user', () async {
    final settings = AppSettingsProvider();
    addTearDown(settings.dispose);
    await settings.ready;
    await settings.setUserId('alice');
    await settings.setThemeMode(ThemeMode.dark);
    await settings.setUserId('bob');
    expect(settings.themeMode, ThemeMode.light);
    await settings.setUserId('alice');
    expect(settings.themeMode, ThemeMode.dark);
  });

  test('profile write keeps original account and values across a switch',
      () async {
    final profile = ProfileProvider();
    addTearDown(profile.dispose);
    await profile.setUser(userId: 'alice');
    final write = profile.updatePersonalData(
        name: 'Alice',
        email: 'alice@example.com',
        age: 30,
        heightCm: 170,
        weightKg: 60);
    final change = profile.setUser(userId: 'bob');
    await Future.wait([write, change]);
    expect(profile.userId, 'bob');
    expect(profile.displayName, isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('bob:profile_name'), isNull);
    await profile.setUser(userId: 'alice');
    // An operation superseded before it starts must not affect either user.
    expect(profile.displayName, isEmpty);
  });

  test('rapid profile loads keep the most recent account', () async {
    SharedPreferences.setMockInitialValues(
        {'alice:profile_name': 'Alice', 'bob:profile_name': 'Bob'});
    final profile = ProfileProvider();
    addTearDown(profile.dispose);
    await Future.wait(
        [profile.setUser(userId: 'alice'), profile.setUser(userId: 'bob')]);
    expect(profile.userId, 'bob');
    expect(profile.displayName, 'Bob');
  });

  test('authentication ignores stale setup reads after sign-out', () async {
    final backend = _Auth();
    final auth = AuthProvider(firebaseAuth: backend);
    addTearDown(auth.dispose);
    addTearDown(backend.changes.close);
    backend.changes.add(_User('alice'));
    backend.changes.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(auth.isAuthenticated, isFalse);
    expect(auth.setupComplete, isFalse);
    expect(auth.isLoading, isFalse);
  });

  testWidgets('gateway binds profile and settings after authentication changes',
      (tester) async {
    final backend = _Auth();
    final auth = AuthProvider(firebaseAuth: backend);
    final settings = AppSettingsProvider();
    final profile = ProfileProvider();
    addTearDown(backend.changes.close);
    addTearDown(auth.dispose);
    addTearDown(settings.dispose);
    addTearDown(profile.dispose);
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: profile),
      ChangeNotifierProvider(create: (_) => FeatureSettingsProvider()),
      ChangeNotifierProvider(create: (_) => CalendarSettingsProvider()),
    ], child: const MaterialApp(home: AppGateway())));
    backend.changes.add(null);
    await tester.pumpAndSettle();
    backend.changes.add(_User('alice'));
    await tester.pumpAndSettle();
    expect(profile.userId, 'alice');
    expect(settings.userId, 'alice');
    expect(find.text('STEP 1 OF 6'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
