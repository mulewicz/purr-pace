import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/models/settings/settings_models.dart';
import 'package:health_tracker_ui/providers/settings/app_settings_provider.dart';
import 'package:health_tracker_ui/providers/settings/calendar_settings_provider.dart';
import 'package:health_tracker_ui/providers/settings/feature_settings_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/settings_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class _Store extends AccountLocalStore {
  _Store(String userId) : super(userId: userId);
  bool failRead = false, failWrite = false;
  Completer<void>? readGate, writeGate;
  final writes = <Map<String, String>>[];
  @override
  Future<String?> readString(String name) async {
    if (readGate != null) await readGate!.future;
    if (failRead) throw StateError('Read failed');
    return super.readString(name);
  }

  @override
  Future<void> writeStrings(Map<String, String> values) async {
    if (writeGate != null) await writeGate!.future;
    if (failWrite) throw StateError('Write failed');
    writes.add(Map.of(values));
    await super.writeStrings(values);
  }
}

class _NativeStore extends InMemorySharedPreferencesStore {
  _NativeStore() : super.empty();
  bool reject = false, throwWrite = false, failRead = false;
  @override
  Future<Map<String, Object>> getAll() async {
    if (failRead) throw StateError('Native read failed');
    return super.getAll();
  }

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (throwWrite) throw StateError('Native write failed');
    if (reject) return false;
    return super.setValue(valueType, key, value);
  }
}

AppSettingsProvider _app(_Store store) => AppSettingsProvider(
    userId: store.userId,
    repositoryFactory: (_) => AppSettingsRepository(store: store));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
      'legacy app preferences remain isolated and migrate on a successful edit',
      () async {
    SharedPreferences.setMockInitialValues({
      'alice:settings_theme': 'dark',
      'alice:settings_language': 'Polski',
      'bob:settings_language': 'Deutsch',
      'guest_settings_notifications': false
    });
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await app.ready;
    expect(app.themeMode, ThemeMode.dark);
    expect(app.language, 'Polski');
    expect(store.writes, isEmpty);
    await app.setAnalyticsEnabled(true);
    final snapshot = await AppSettingsRepository(store: store).load();
    expect(snapshot.analyticsEnabled, isTrue);
    expect(snapshot.language, 'Polski');
    expect(
        (await SharedPreferences.getInstance())
            .getString('alice:settings_theme'),
        'dark');
    expect(
        (await AppSettingsRepository(store: AccountLocalStore(userId: 'bob'))
                .load())
            .language,
        'Deutsch');
    expect(
        (await AppSettingsRepository(store: AccountLocalStore.guest()).load())
            .notificationsEnabled,
        isFalse);
  });

  test(
      'legacy calendar selection is loaded and the next edit writes one record',
      () async {
    final store = _Store('alice');
    SharedPreferences.setMockInitialValues({
      store.key('calendar_enabled_modules'): ['work', 'sport'],
      store.key('calendar_selected_module'): 'work'
    });
    final settings = CalendarSettingsProvider(store: store);
    addTearDown(settings.dispose);
    await settings.ready;
    expect(settings.selected, CalendarKind.work);
    await settings.setEnabled(CalendarKind.work, false);
    expect(settings.selected, CalendarKind.sport);
    expect(store.writes.single.keys, [CalendarSettingsRepository.storageKey]);
    final restored = await CalendarSettingsRepository(store: store).load();
    expect(restored.enabled, {CalendarKind.sport});
    expect(restored.selected, CalendarKind.sport);
    expect(
        (await SharedPreferences.getInstance())
            .getStringList(store.key('calendar_enabled_modules')),
        ['work', 'sport']);
  });

  test('feature snapshot reads previous unversioned values', () async {
    final store = _Store('alice');
    await store.writeString(FeatureSettingsRepository.storageKey,
        '{"period":true,"sleep":false,"workouts":false,"insights":true}');
    final features = FeatureSettingsProvider(store: store);
    addTearDown(features.dispose);
    final edit = features.setSleepEnabled(true);
    await edit;
    expect(features.periodTrackerEnabled, isTrue);
    expect(features.workoutHistoryEnabled, isFalse);
    expect(features.insightsEnabled, isTrue);
    expect(
        (await FeatureSettingsRepository(store: store).load()).sleep, isTrue);
  });

  test('rapid app edits compose over the latest confirmed snapshot', () async {
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await Future.wait([
      app.setNotificationsEnabled(false),
      app.setThemeMode(ThemeMode.dark),
      app.setLanguage('Polski'),
      app.setAnalyticsEnabled(true),
      app.setDataSharingEnabled(true),
      app.setBiometricLockEnabled(true)
    ]);
    await app.flush();
    final saved = await AppSettingsRepository(store: store).load();
    expect(
        saved.toJson(),
        const AppSettingsSnapshot(
                notificationsEnabled: false,
                themeMode: ThemeMode.dark,
                language: 'Polski',
                analyticsEnabled: true,
                dataSharingEnabled: true,
                biometricLockEnabled: true)
            .toJson());
  });

  test('rapid calendar edits keep enabled modes and selection consistent',
      () async {
    final settings = CalendarSettingsProvider(store: _Store('alice'));
    addTearDown(settings.dispose);
    await Future.wait([
      settings.setEnabled(CalendarKind.work, true),
      settings.select(CalendarKind.work),
      settings.setEnabled(CalendarKind.sport, false),
      settings.setEnabled(CalendarKind.period, true)
    ]);
    expect(settings.visibleCalendars, [CalendarKind.work, CalendarKind.period]);
    expect(settings.selected, CalendarKind.work);
    await settings.setEnabled(CalendarKind.work, false);
    expect(settings.selected, CalendarKind.period);
    await settings.setEnabled(CalendarKind.period, false);
    expect(settings.visibleCalendars, isEmpty);
    await settings.flush();
  });

  test('disabled calendar selection does not write an invalid record',
      () async {
    final store = _Store('alice');
    final settings = CalendarSettingsProvider(store: store);
    addTearDown(settings.dispose);
    await settings.select(CalendarKind.work);
    expect(store.writes, isEmpty);
    expect(settings.selected, CalendarKind.sport);
  });

  test('calendar enabled collection is a defensive immutable copy', () {
    final enabled = {CalendarKind.work};
    final state =
        CalendarSettingsSnapshot(enabled: enabled, selected: CalendarKind.work);
    enabled.clear();
    expect(state.enabled, {CalendarKind.work});
    expect(() => state.enabled.clear(), throwsUnsupportedError);
  });

  for (final domain in ['app', 'features', 'calendar']) {
    test(
        '$domain failed write leaves confirmed memory and stored data intact and supports retry',
        () async {
      final store = _Store('alice');
      final app = _app(store);
      final features = FeatureSettingsProvider(store: store);
      final calendar = CalendarSettingsProvider(store: store);
      addTearDown(app.dispose);
      addTearDown(features.dispose);
      addTearDown(calendar.dispose);
      await Future.wait([app.ready, features.ready, calendar.ready]);
      store.failWrite = true;
      final operation = switch (domain) {
        'app' => app.setThemeMode(ThemeMode.dark),
        'features' => features.setSleepEnabled(true),
        _ => calendar.setEnabled(CalendarKind.work, true),
      };
      await expectLater(operation, throwsStateError);
      expect(app.themeMode, ThemeMode.light);
      expect(features.sleepEnabled, isFalse);
      expect(calendar.isEnabled(CalendarKind.work), isFalse);
      expect(store.writes, isEmpty);
      store.failWrite = false;
      await switch (domain) {
        'app' => app.retryStorage(),
        'features' => features.retryStorage(),
        _ => calendar.retryStorage(),
      };
      expect(
          switch (domain) {
            'app' => app.themeMode == ThemeMode.dark,
            'features' => features.sleepEnabled,
            _ => calendar.isEnabled(CalendarKind.work),
          },
          isTrue);
      expect(store.writes, hasLength(1));
    });

    test('$domain read failure blocks writes until a successful reload',
        () async {
      final store = _Store('alice')..failRead = true;
      final app = _app(store);
      final features = FeatureSettingsProvider(store: store);
      final calendar = CalendarSettingsProvider(store: store);
      addTearDown(app.dispose);
      addTearDown(features.dispose);
      addTearDown(calendar.dispose);
      await Future.wait([app.ready, features.ready, calendar.ready]);
      final operation = switch (domain) {
        'app' => app.setThemeMode(ThemeMode.dark),
        'features' => features.setSleepEnabled(true),
        _ => calendar.setEnabled(CalendarKind.work, true),
      };
      await expectLater(operation, throwsStateError);
      expect(store.writes, isEmpty);
      store.failRead = false;
      await switch (domain) {
        'app' => app.retryStorage(),
        'features' => features.retryStorage(),
        _ => calendar.retryStorage(),
      };
      await switch (domain) {
        'app' => app.setThemeMode(ThemeMode.dark),
        'features' => features.setSleepEnabled(true),
        _ => calendar.setEnabled(CalendarKind.work, true),
      };
      expect(store.writes, hasLength(1));
    });
  }

  test('a failed app edit cannot leak into a later successful change',
      () async {
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await app.ready;
    store.failWrite = true;
    await expectLater(app.setLanguage('Polski'), throwsStateError);
    store.failWrite = false;
    await app.setAnalyticsEnabled(true);
    final saved = await AppSettingsRepository(store: store).load();
    expect(saved.language, 'English');
    expect(saved.analyticsEnabled, isTrue);
    expect(app.storageError, isNull);
  });

  test('an app edit waiting on disk is not published before confirmation',
      () async {
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await app.ready;
    final gate = Completer<void>();
    store.writeGate = gate;
    final edit = app.setThemeMode(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);
    expect(app.themeMode, ThemeMode.light);
    gate.complete();
    await edit;
    expect(app.themeMode, ThemeMode.dark);
  });

  test(
      'accepted changes finish for the old account without changing the new account',
      () async {
    final alice = _Store('alice'), bob = _Store('bob');
    final app = AppSettingsProvider(
        userId: 'alice',
        repositoryFactory: (uid) =>
            AppSettingsRepository(store: uid == 'alice' ? alice : bob));
    addTearDown(app.dispose);
    await app.ready;
    final gate = Completer<void>();
    alice.writeGate = gate;
    final edit = app.setLanguage('Polski');
    await Future<void>.delayed(Duration.zero);
    await app.setUserId('bob');
    expect(app.language, 'English');
    gate.complete();
    await edit;
    expect(app.userId, 'bob');
    expect(app.language, 'English');
    expect(
        (await AppSettingsRepository(store: alice).load()).language, 'Polski');
    expect(
        (await AppSettingsRepository(store: bob).load()).language, 'English');
  });

  test('old account settings cannot be resurrected after clearing local data',
      () async {
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await app.ready;
    final gate = Completer<void>();
    store.writeGate = gate;
    final edit = app.setThemeMode(ThemeMode.dark);
    await Future<void>.delayed(Duration.zero);
    await AccountLocalStore(userId: 'alice').clearAccount();
    gate.complete();
    await edit;
    final fresh =
        await AppSettingsRepository(store: AccountLocalStore(userId: 'alice'))
            .load();
    expect(fresh.themeMode, ThemeMode.light);
  });

  test('a startup edit preserves loaded values even when its UI is disposed',
      () async {
    final store = _Store('alice');
    await FeatureSettingsRepository(store: store)
        .save(const FeatureSettingsSnapshot(period: true, workouts: false));
    final gate = Completer<void>();
    store.readGate = gate;
    final features = FeatureSettingsProvider(store: store);
    final edit = features.setSleepEnabled(true);
    features.dispose();
    gate.complete();
    await edit;
    final saved = await FeatureSettingsRepository(store: store).load();
    expect(saved.period, isTrue);
    expect(saved.sleep, isTrue);
    expect(saved.workouts, isFalse);
  });

  for (final key in [
    AppSettingsRepository.storageKey,
    FeatureSettingsRepository.storageKey,
    CalendarSettingsRepository.storageKey
  ]) {
    test('$key malformed data stays untouched while edits are blocked',
        () async {
      final store = _Store('alice');
      await store.writeString(key, '{broken');
      final app = _app(store),
          features = FeatureSettingsProvider(store: store),
          calendar = CalendarSettingsProvider(store: store);
      addTearDown(app.dispose);
      addTearDown(features.dispose);
      addTearDown(calendar.dispose);
      await Future.wait([app.ready, features.ready, calendar.ready]);
      final edit = key == AppSettingsRepository.storageKey
          ? app.setThemeMode(ThemeMode.dark)
          : key == FeatureSettingsRepository.storageKey
              ? features.setSleepEnabled(true)
              : calendar.setEnabled(CalendarKind.work, true);
      await expectLater(edit, throwsStateError);
      expect(await store.readString(key), '{broken');
      expect(store.writes, isEmpty);
    });
  }

  test('invalid language is rejected before any disk write', () async {
    final store = _Store('alice');
    final app = _app(store);
    addTearDown(app.dispose);
    await app.ready;
    await expectLater(app.setLanguage('Unknown'), throwsFormatException);
    expect(app.language, 'English');
    expect(store.writes, isEmpty);
  });

  for (final throwing in [false, true]) {
    test(
        'native ${throwing ? 'exception' : 'false result'} does not leave an unconfirmed value in the preference cache',
        () async {
      final native = _NativeStore();
      SharedPreferencesStorePlatform.instance = native;
      final store = AccountLocalStore(userId: 'alice');
      await store.writeString('record', 'confirmed');
      native.reject = !throwing;
      native.throwWrite = throwing;
      await expectLater(
          store.writeString('record', 'unsaved'), throwsStateError);
      expect(await store.readString('record'), 'confirmed');
      native.reject = false;
      native.throwWrite = false;
      await store.writeString('record', 'retry');
      expect(await store.readString('record'), 'retry');
    });
  }

  test(
      'a rejected native snapshot does not become visible on repository reload',
      () async {
    final native = _NativeStore();
    SharedPreferencesStorePlatform.instance = native;
    final store = AccountLocalStore(userId: 'alice');
    final repository = AppSettingsRepository(store: store);
    await repository.save(const AppSettingsSnapshot(language: 'Polski'));
    native.reject = true;
    await expectLater(
        repository.save(const AppSettingsSnapshot(language: 'Deutsch')),
        throwsStateError);
    expect(
        (await AppSettingsRepository(store: store).load()).language, 'Polski');
  });

  test(
      'clearing an account removes new and legacy settings while preserving other accounts',
      () async {
    SharedPreferences.setMockInitialValues(
        {'alice:settings_theme': 'dark', 'bob:settings_theme': 'dark'});
    final alice = AccountLocalStore(userId: 'alice'),
        bob = AccountLocalStore(userId: 'bob');
    await AppSettingsRepository(store: alice)
        .save(const AppSettingsSnapshot(language: 'Polski'));
    await AppSettingsRepository(store: bob)
        .save(const AppSettingsSnapshot(language: 'Deutsch'));
    await alice.clearAccount();
    expect(
        (await AppSettingsRepository(store: AccountLocalStore(userId: 'alice'))
                .load())
            .language,
        'English');
    expect(
        (await AppSettingsRepository(store: bob).load()).language, 'Deutsch');
    expect(
        (await SharedPreferences.getInstance())
            .containsKey('alice:settings_theme'),
        isFalse);
  });
  test('uncertain cache remains unreadable until a failed reload can recover',
      () async {
    final native = _NativeStore();
    SharedPreferencesStorePlatform.instance = native;
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString('record', 'confirmed');
    native.reject = true;
    native.failRead = true;
    await expectLater(store.writeString('record', 'unsaved'), throwsStateError);
    await expectLater(store.readString('record'), throwsStateError);
    native.failRead = false;
    expect(await store.readString('record'), 'confirmed');
  });
  test('a read immediately followed by a rejected write sees confirmed data',
      () async {
    final native = _NativeStore();
    SharedPreferencesStorePlatform.instance = native;
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString('record', 'confirmed');
    native.reject = true;
    final read = store.readString('record');
    final write = store.writeString('record', 'unsaved');
    await expectLater(write, throwsStateError);
    expect(await read, 'confirmed');
    expect(await store.readString('record'), 'confirmed');
  });
}
