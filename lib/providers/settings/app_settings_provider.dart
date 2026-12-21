import 'package:material_ui/material_ui.dart';

import '../../models/settings/settings_models.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/settings_repository.dart';
import '../shared/lifecycle_change_notifier.dart';
import '../shared/stored_settings_controller.dart';

class AppSettingsProvider extends LifecycleChangeNotifier {
  AppSettingsProvider(
      {String? userId,
      SettingsRepository<AppSettingsSnapshot> Function(String?)?
          repositoryFactory})
      : _userId = userId,
        _repositoryFactory = repositoryFactory ?? _defaultRepository {
    _controller = _createController();
  }
  static AppSettingsRepository _defaultRepository(String? userId) =>
      AppSettingsRepository(
          store: userId == null
              ? AccountLocalStore.guest()
              : AccountLocalStore(userId: userId));
  final SettingsRepository<AppSettingsSnapshot> Function(String?)
      _repositoryFactory;
  late StoredSettingsController<AppSettingsSnapshot> _controller;
  String? _userId;
  StoredSettingsController<AppSettingsSnapshot> _createController() =>
      StoredSettingsController<AppSettingsSnapshot>(
          repository: _repositoryFactory(_userId),
          initialValue: const AppSettingsSnapshot(),
          label: 'App settings')
        ..addListener(notifyListeners);
  Future<void> get ready => _controller.ready;
  String? get userId => _userId;
  bool get isLoading => _controller.isLoading;
  String? get storageError => _controller.storageError;
  bool get notificationsEnabled => _controller.value.notificationsEnabled;
  String get language => _controller.value.language;
  ThemeMode get themeMode => _controller.value.themeMode;
  bool get analyticsEnabled => _controller.value.analyticsEnabled;
  bool get dataSharingEnabled => _controller.value.dataSharingEnabled;
  bool get biometricLockEnabled => _controller.value.biometricLockEnabled;

  Future<void> setUserId(String? userId) async {
    if (isDisposed) return;
    if (_userId == userId) {
      await ready;
      return;
    }
    _controller.removeListener(notifyListeners);
    _controller.dispose();
    _userId = userId;
    _controller = _createController();
    notifyListeners();
    await ready;
  }

  Future<void> setNotificationsEnabled(bool value) => _controller
      .change((state) => state.copyWith(notificationsEnabled: value));
  Future<void> setLanguage(String value) =>
      _controller.change((state) => state.copyWith(language: value));
  Future<void> setThemeMode(ThemeMode value) =>
      _controller.change((state) => state.copyWith(themeMode: value));
  Future<void> setAnalyticsEnabled(bool value) =>
      _controller.change((state) => state.copyWith(analyticsEnabled: value));
  Future<void> setDataSharingEnabled(bool value) =>
      _controller.change((state) => state.copyWith(dataSharingEnabled: value));
  Future<void> setBiometricLockEnabled(bool value) => _controller
      .change((state) => state.copyWith(biometricLockEnabled: value));
  Future<void> flush() => _controller.flush();
  Future<void> retryStorage() => _controller.retryStorage();
  @override
  void dispose() {
    _controller.removeListener(notifyListeners);
    _controller.dispose();
    super.dispose();
  }
}
