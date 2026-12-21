import '../models/settings/settings_models.dart';
import 'account_local_store.dart';
import 'json_snapshot_store.dart';

abstract interface class SettingsRepository<T> {
  Future<T> load();
  Future<void> save(T settings);
  Future<void> flush();
}

class AppSettingsRepository implements SettingsRepository<AppSettingsSnapshot> {
  AppSettingsRepository({required AccountLocalStore store})
      : _store = store,
        _snapshots = JsonSnapshotStore<AppSettingsSnapshot>(
            store: store,
            storageKey: storageKey,
            decode: AppSettingsSnapshot.fromJson,
            encode: (state) => state.toJson());
  static const storageKey = 'app_settings_v1';
  final AccountLocalStore _store;
  final JsonSnapshotStore<AppSettingsSnapshot> _snapshots;
  @override
  Future<AppSettingsSnapshot> load() async =>
      await _snapshots.load() ??
      AppSettingsSnapshot.fromLegacy(
          await _store.readLegacyAppSettingsValues());
  @override
  Future<void> save(AppSettingsSnapshot settings) => _snapshots.save(settings);
  @override
  Future<void> flush() => _snapshots.flush();
}

class FeatureSettingsRepository
    implements SettingsRepository<FeatureSettingsSnapshot> {
  FeatureSettingsRepository({required AccountLocalStore store})
      : _snapshots = JsonSnapshotStore<FeatureSettingsSnapshot>(
            store: store,
            storageKey: storageKey,
            decode: FeatureSettingsSnapshot.fromJson,
            encode: (state) => state.toJson());
  static const storageKey = 'feature_settings_v1';
  final JsonSnapshotStore<FeatureSettingsSnapshot> _snapshots;
  @override
  Future<FeatureSettingsSnapshot> load() async =>
      await _snapshots.load() ?? const FeatureSettingsSnapshot();
  @override
  Future<void> save(FeatureSettingsSnapshot settings) =>
      _snapshots.save(settings);
  @override
  Future<void> flush() => _snapshots.flush();
}

class CalendarSettingsRepository
    implements SettingsRepository<CalendarSettingsSnapshot> {
  CalendarSettingsRepository({required AccountLocalStore store})
      : _store = store,
        _snapshots = JsonSnapshotStore<CalendarSettingsSnapshot>(
            store: store,
            storageKey: storageKey,
            decode: CalendarSettingsSnapshot.fromJson,
            encode: (state) => state.toJson());
  static const storageKey = 'calendar_settings_v1';
  final AccountLocalStore _store;
  final JsonSnapshotStore<CalendarSettingsSnapshot> _snapshots;
  @override
  Future<CalendarSettingsSnapshot> load() async {
    final snapshot = await _snapshots.load();
    if (snapshot != null) return snapshot;
    final enabled = await _store.readStringList('calendar_enabled_modules');
    final selected = await _store.readString('calendar_selected_module');
    return CalendarSettingsSnapshot.fromLegacy(enabled, selected);
  }

  @override
  Future<void> save(CalendarSettingsSnapshot settings) =>
      _snapshots.save(settings);
  @override
  Future<void> flush() => _snapshots.flush();
}
