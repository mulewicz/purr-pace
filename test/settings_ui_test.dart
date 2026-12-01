import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/providers/app_settings_provider.dart';
import 'package:health_tracker_ui/providers/auth_provider.dart';
import 'package:health_tracker_ui/providers/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/feature_settings_provider.dart';
import 'package:health_tracker_ui/providers/health_provider.dart';
import 'package:health_tracker_ui/providers/profile_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/settings_repository.dart';
import 'package:health_tracker_ui/models/settings_models.dart';
import 'package:health_tracker_ui/repositories/profile_repository.dart';
import 'package:health_tracker_ui/screens/settings_screen.dart';
import 'package:health_tracker_ui/widgets/settings/data_source_settings.dart';
import 'package:health_tracker_ui/widgets/settings/module_settings.dart';
import 'package:health_tracker_ui/widgets/settings/personal_data_form.dart';
import 'package:health_tracker_ui/widgets/settings/preference_settings.dart';
import 'package:health_tracker_ui/widgets/settings/profile_choices.dart';
import 'package:health_tracker_ui/widgets/settings/settings_account_actions.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store extends AccountLocalStore {
  _Store() : super(userId: 'settings-test');
  bool fail = false;
  bool failRead = false;
  Completer<void>? gate;
  Completer<void>? readGate;
  @override
  Future<String?> readString(String name) async {
    if (readGate != null && name == ProfileRepository.storageKey) {
      await readGate!.future;
    }
    if (failRead) throw StateError('Read failed');
    return super.readString(name);
  }

  int writes = 0;
  @override
  Future<void> writeStrings(Map<String, String> values) async {
    writes++;
    if (fail) throw StateError('Write failed');
    if (gate != null) await gate!.future;
    await super.writeStrings(values);
  }

  @override
  Future<void> writeString(String name, String value) => fail
      ? Future<void>.error(StateError('Write failed'))
      : super.writeString(name, value);
}

class _Preferences extends AppSettingsProvider {
  bool fail = false;
  Completer<void>? gate;
  int attempts = 0;
  Future<void> _before() async {
    attempts++;
    if (fail) throw StateError('Write failed');
    if (gate != null) await gate!.future;
  }

  @override
  Future<void> setLanguage(String value) async {
    await _before();
    await super.setLanguage(value);
  }

  @override
  Future<void> setThemeMode(ThemeMode value) async {
    await _before();
    await super.setThemeMode(value);
  }

  @override
  Future<void> setAnalyticsEnabled(bool value) async {
    await _before();
    await super.setAnalyticsEnabled(value);
  }
}

class _Backend extends Fake implements FirebaseAuth {
  bool fail = true;
  @override
  Stream<User?> authStateChanges() => const Stream<User?>.empty();
  @override
  Future<void> signOut() async {
    if (fail) throw StateError('Offline');
  }
}

class _OldHealth extends HealthProvider {
  @override
  DateTime? get lastSyncedAt => DateTime(2024, 3, 10, 9, 7);
}

class _ActionsAuth extends AuthProvider {
  _ActionsAuth() : super(firebaseAuth: _Backend());
  int deletions = 0;
  bool failDeletion = true;
  @override
  Future<void> deleteLocalAccount() async {
    deletions++;
    if (failDeletion) throw StateError('Storage unavailable');
  }
}

Finder _field(String label) => find.byWidgetPredicate(
    (widget) => widget is TextField && widget.decoration?.labelText == label);

Future<GlobalKey<NavigatorState>> _open(
    WidgetTester tester, void Function(BuildContext) action,
    {ProfileProvider? profile,
    AppSettingsProvider? preferences,
    FeatureSettingsProvider? features,
    CalendarSettingsProvider? calendars,
    HealthProvider? health,
    AuthProvider? auth,
    bool fullScreen = false,
    bool waitForProfile = true}) async {
  await tester.binding.setSurfaceSize(const Size(430, 932));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final p = profile ?? ProfileProvider();
  final prefs = preferences ?? AppSettingsProvider();
  final f = features ?? FeatureSettingsProvider();
  final c = calendars ?? CalendarSettingsProvider();
  final h = health ?? HealthProvider();
  final a = auth ?? AuthProvider(firebaseAuth: _Backend());
  for (final notifier in [p, prefs, f, c, h, a]) {
    addTearDown(notifier.dispose);
  }
  await Future.wait(
      [if (waitForProfile) p.ready, prefs.ready, f.ready, c.ready, h.ready]);
  final navigator = GlobalKey<NavigatorState>();
  await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: p),
        ChangeNotifierProvider.value(value: prefs),
        ChangeNotifierProvider.value(value: f),
        ChangeNotifierProvider.value(value: c),
        ChangeNotifierProvider.value(value: h),
        ChangeNotifierProvider.value(value: a),
      ],
      child: MaterialApp(
          navigatorKey: navigator,
          routes: {'/home': (_) => const Scaffold(body: Text('Signed out'))},
          home: Builder(
              builder: (context) => Scaffold(
                  body: TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                              builder: (context) => fullScreen
                                  ? const SettingsScreen()
                                  : Scaffold(
                                      appBar: AppBar(
                                          title: const Text('Settings page')),
                                      body: TextButton(
                                          onPressed: () => action(context),
                                          child: const Text('Open'))))),
                      child: const Text('Go')))))));
  await tester.tap(find.text('Go'));
  await tester.pumpAndSettle();
  if (!fullScreen) {
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }
  return navigator;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<ProfileProvider> _profile(_Store store) async {
  final profile = ProfileProvider(
      repositoryFactory: (_) => ProfileRepository(store: store));
  await profile.setUser(userId: 'settings-test');
  await profile.updatePersonalData(
      name: 'Alice',
      email: 'alice@example.com',
      age: 30,
      heightCm: 170,
      weightKg: 60);
  return profile;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('settings screen opens the extracted personal data form',
      (tester) async {
    final profile = await _profile(_Store());
    await _open(tester, (_) {}, profile: profile, fullScreen: true);
    expect(find.text('Control center'), findsOneWidget);
    await _tap(tester, 'Personal data');
    expect(_field('Full name'), findsOneWidget);
    expect(find.text('alice@example.com'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('personal data validates and keeps input after a failed save',
      (tester) async {
    final store = _Store();
    final profile = await _profile(store);
    store.fail = true;
    await _open(tester, showSettingsPersonalData, profile: profile);
    await tester.enterText(_field('Email address'), 'invalid');
    await _tap(tester, 'Save changes');
    expect(find.text('Enter a valid email address'), findsOneWidget);
    await tester.enterText(_field('Email address'), 'updated@example.com');
    await tester.enterText(_field('Full name'), 'Updated Alice');
    await _tap(tester, 'Save changes');
    expect(profile.displayName, 'Alice');
    expect(find.text('Updated Alice'), findsOneWidget);
    expect(find.text('Could not save your changes. Please try again.'),
        findsOneWidget);
    store.fail = false;
    await _tap(tester, 'Save changes');
    expect(profile.displayName, 'Updated Alice');
    expect(profile.email, 'updated@example.com');
    expect(find.text('Settings page'), findsOneWidget);
    expect(find.text('Save changes'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'personal data rejects zero and integers outside the supported range',
      (tester) async {
    final store = _Store();
    final profile = await _profile(store);
    final writes = store.writes;
    await _open(tester, showSettingsPersonalData, profile: profile);
    await tester.enterText(_field('Age'), '0');
    await tester.enterText(_field('Height'), '999999999999999999999999999999');
    await _tap(tester, 'Save changes');
    expect(find.text('Required'), findsNWidgets(2));
    expect(store.writes, writes);
    expect(tester.takeException(), isNull);
  });

  for (final choice in ['personal', 'avatar', 'goals']) {
    testWidgets('$choice submits once and cannot pop the page after dismissal',
        (tester) async {
      final store = _Store();
      final profile = await _profile(store);
      final writes = store.writes;
      final gate = Completer<void>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      store.gate = gate;
      final navigator = await _open(tester, (context) {
        switch (choice) {
          case 'personal':
            showSettingsPersonalData(context);
          case 'avatar':
            showSettingsAvatarPicker(context);
          case 'goals':
            showSettingsHealthGoals(context);
        }
      }, profile: profile);
      if (choice == 'goals') await _tap(tester, 'Move more');
      if (choice == 'avatar') {
        await tester.tap(find.bySemanticsLabel('Avatar 2'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Avatar 3'));
        await tester.pump();
      } else {
        final label = choice == 'personal' ? 'Save changes' : 'Save goals';
        await _tap(tester, label);
        await _tap(tester, label);
      }
      expect(store.writes, writes + 1);
      navigator.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 10));
      gate.complete();
      await profile.flush();
      await tester.pumpAndSettle();
      expect(find.text('Settings page'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'avatar retries a failed save without publishing the failed choice',
      (tester) async {
    final store = _Store();
    final profile = await _profile(store);
    final before = profile.selectedAvatar;
    store.fail = true;
    await _open(tester, showSettingsAvatarPicker, profile: profile);
    await tester.tap(find.bySemanticsLabel('Avatar 2'));
    await tester.pumpAndSettle();
    expect(profile.selectedAvatar, before);
    store.fail = false;
    await tester.tap(find.bySemanticsLabel('Avatar 2'));
    await tester.pumpAndSettle();
    expect(profile.selectedAvatar, ProfileProvider.avatars[1]);
    expect(find.text('Settings page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goals require a selection and preserve it after a failed save',
      (tester) async {
    final store = _Store();
    final profile = await _profile(store);
    await _open(tester, showSettingsHealthGoals, profile: profile);
    await _tap(tester, 'Save goals');
    expect(find.text('Choose at least one goal.'), findsOneWidget);
    await _tap(tester, 'Sleep better');
    store.fail = true;
    await _tap(tester, 'Save goals');
    expect(profile.healthGoals, isEmpty);
    expect(
        tester
            .widget<CheckboxListTile>(
                find.widgetWithText(CheckboxListTile, 'Sleep better'))
            .value,
        isTrue);
    store.fail = false;
    await _tap(tester, 'Save goals');
    expect(profile.healthGoals, ['Sleep better']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('personal form scrolls above the keyboard', (tester) async {
    await _open(tester, showSettingsPersonalData);
    tester.view.viewInsets =
        FakeViewPadding(bottom: 300 * tester.view.devicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text('Save changes')).dy, lessThan(632));
    expect(tester.takeException(), isNull);
  });

  for (final theme in [false, true]) {
    testWidgets(
        '${theme ? 'theme' : 'language'} handles failure and retries in the same sheet',
        (tester) async {
      final prefs = _Preferences()..fail = true;
      await _open(
          tester, theme ? showSettingsThemePicker : showSettingsLanguagePicker,
          preferences: prefs);
      final label = theme ? 'Dark' : 'Polski';
      await _tap(tester, label);
      expect(find.text('Could not save your changes. Please try again.'),
          findsOneWidget);
      prefs.fail = false;
      await _tap(tester, label);
      expect(
          theme
              ? prefs.themeMode == ThemeMode.dark
              : prefs.language == 'Polski',
          isTrue);
      expect(find.text('Settings page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        '${theme ? 'theme' : 'language'} submits once and cannot close the page after dismissal',
        (tester) async {
      final gate = Completer<void>();
      addTearDown(() {
        if (!gate.isCompleted) gate.complete();
      });
      final prefs = _Preferences()..gate = gate;
      final navigator = await _open(
          tester, theme ? showSettingsThemePicker : showSettingsLanguagePicker,
          preferences: prefs);
      await _tap(tester, theme ? 'Dark' : 'Polski');
      await _tap(tester, theme ? 'Light' : 'Deutsch');
      expect(prefs.attempts, 1);
      navigator.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 10));
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Settings page'), findsOneWidget);
      expect(navigator.currentState!.canPop(), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('privacy switch reports a failure and ignores taps while saving',
      (tester) async {
    final prefs = _Preferences()..fail = true;
    await _open(tester, showSettingsPrivacy, preferences: prefs);
    await _tap(tester, 'Anonymous analytics');
    expect(find.text('Could not save your changes. Please try again.'),
        findsOneWidget);
    prefs.fail = false;
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    prefs.gate = gate;
    await _tap(tester, 'Anonymous analytics');
    await _tap(tester, 'Anonymous analytics');
    expect(prefs.attempts, 2);
    gate.complete();
    await tester.pumpAndSettle();
    expect(prefs.analyticsEnabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('module switch reports a storage failure and can be used again',
      (tester) async {
    final store = _Store()..fail = true;
    final features = FeatureSettingsProvider(store: store);
    await _open(tester, showSettingsHealthModules, features: features);
    await _tap(tester, 'Sleep');
    expect(find.text('Could not save your changes. Please try again.'),
        findsOneWidget);
    expect(features.sleepEnabled, isFalse);
    store.fail = false;
    await _tap(tester, 'Sleep');
    await features.flush();
    expect(features.sleepEnabled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar modules still persist after extraction',
      (tester) async {
    final store = _Store();
    final calendars = CalendarSettingsProvider(store: store);
    await _open(tester, showSettingsCalendarModules, calendars: calendars);
    await _tap(tester, 'Work / School');
    expect(calendars.isEnabled(CalendarKind.work), isTrue);
    final restored = CalendarSettingsProvider(store: store);
    addTearDown(restored.dispose);
    await restored.ready;
    expect(restored.isEnabled(CalendarKind.work), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('data sources show the actual date of an older synchronization',
      (tester) async {
    await _open(tester, showSettingsDataSources, health: _OldHealth());
    expect(find.text('Last synced 10.3.2024 at 09:07'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed sign-out keeps the page open and exposes a retry',
      (tester) async {
    final backend = _Backend();
    final auth = AuthProvider(firebaseAuth: backend);
    await _open(tester, signOutFromSettings, auth: auth);
    expect(find.text('Could not sign out. Try again.'), findsOneWidget);
    expect(find.text('Settings page'), findsOneWidget);
    backend.fail = false;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Signed out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'personal data waits for the stored profile before creating fields',
      (tester) async {
    final store = _Store();
    final original = await _profile(store);
    original.dispose();
    final gate = Completer<void>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete();
    });
    store.readGate = gate;
    final profile = ProfileProvider(
        repositoryFactory: (_) => ProfileRepository(store: store));
    final loading = profile.setUser(userId: 'settings-test');
    await _open(tester, showSettingsPersonalData,
        profile: profile, waitForProfile: false);
    expect(_field('Full name'), findsNothing);
    gate.complete();
    await loading;
    await tester.pumpAndSettle();
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('alice@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling local data removal leaves the account untouched',
      (tester) async {
    final auth = _ActionsAuth();
    await _open(tester, confirmLocalAccountDeletion, auth: auth);
    await _tap(tester, 'Cancel');
    expect(auth.deletions, 0);
    expect(find.text('Settings page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed local data removal stays on the page and allows retry',
      (tester) async {
    final auth = _ActionsAuth();
    await _open(tester, confirmLocalAccountDeletion, auth: auth);
    await _tap(tester, 'Delete');
    expect(auth.deletions, 1);
    expect(find.text('Could not complete clearing local data. Try again.'),
        findsOneWidget);
    expect(find.text('Settings page'), findsOneWidget);
    auth.failDeletion = false;
    await _tap(tester, 'Open');
    await _tap(tester, 'Delete');
    expect(auth.deletions, 2);
    expect(find.text('Signed out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'failed module toggle stays unchanged and the retry notice saves its original intent',
      (tester) async {
    final store = _Store()..fail = true;
    final features = FeatureSettingsProvider(store: store);
    await _open(tester, showSettingsHealthModules, features: features);
    await _tap(tester, 'Sleep');
    expect(features.sleepEnabled, isFalse);
    expect(find.text('Try again'), findsOneWidget);
    store.fail = false;
    await _tap(tester, 'Try again');
    expect(features.sleepEnabled, isTrue);
    expect(features.storageError, isNull);
    expect(find.text('Try again'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'calendar retry saves enabled modes together with the selected mode',
      (tester) async {
    final store = _Store()..fail = true;
    final calendars = CalendarSettingsProvider(store: store);
    await _open(tester, showSettingsCalendarModules, calendars: calendars);
    await _tap(tester, 'Work / School');
    expect(calendars.isEnabled(CalendarKind.work), isFalse);
    store.fail = false;
    await _tap(tester, 'Try again');
    expect(calendars.isEnabled(CalendarKind.work), isTrue);
    final saved = await CalendarSettingsRepository(store: store).load();
    expect(saved.enabled, {CalendarKind.sport, CalendarKind.work});
    expect(saved.selected, CalendarKind.sport);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'theme read error can be retried without replacing the saved settings',
      (tester) async {
    final store = _Store()..failRead = true;
    final preferences = AppSettingsProvider(
        userId: 'settings-test',
        repositoryFactory: (_) => AppSettingsRepository(store: store));
    await _open(tester, showSettingsThemePicker, preferences: preferences);
    await _tap(tester, 'Dark');
    expect(preferences.themeMode, ThemeMode.light);
    expect(find.text('Try again'), findsOneWidget);
    store.failRead = false;
    await AppSettingsRepository(store: store)
        .save(const AppSettingsSnapshot(themeMode: ThemeMode.dark));
    await _tap(tester, 'Try again');
    expect(preferences.themeMode, ThemeMode.dark);
    expect(find.text('Try again'), findsNothing);
    await _tap(tester, 'Light');
    expect(preferences.themeMode, ThemeMode.light);
    expect(find.text('Settings page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
