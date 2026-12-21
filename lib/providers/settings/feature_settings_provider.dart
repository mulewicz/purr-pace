import '../../models/settings/settings_models.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/settings_repository.dart';
import '../shared/stored_settings_controller.dart';

class FeatureSettingsProvider
    extends StoredSettingsController<FeatureSettingsSnapshot> {
  FeatureSettingsProvider(
      {AccountLocalStore? store,
      SettingsRepository<FeatureSettingsSnapshot>? repository})
      : super(
            repository: repository ??
                FeatureSettingsRepository(
                    store: store ?? AccountLocalStore.guest()),
            initialValue: const FeatureSettingsSnapshot(),
            label: 'Module settings');
  bool get periodTrackerEnabled => value.period;
  bool get sleepEnabled => value.sleep;
  bool get workoutHistoryEnabled => value.workouts;
  bool get insightsEnabled => value.insights;
  Future<void> setPeriodTrackerEnabled(bool enabled) =>
      change((state) => state.copyWith(period: enabled));
  Future<void> setSleepEnabled(bool enabled) =>
      change((state) => state.copyWith(sleep: enabled));
  Future<void> setWorkoutHistoryEnabled(bool enabled) =>
      change((state) => state.copyWith(workouts: enabled));
  Future<void> setInsightsEnabled(bool enabled) =>
      change((state) => state.copyWith(insights: enabled));
}
