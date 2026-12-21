import 'package:material_ui/material_ui.dart';

const settingsLanguages = ['English', 'Polski', 'Deutsch', 'Español'];

enum CalendarKind { work, period, sport, weather }

class AppSettingsSnapshot {
  const AppSettingsSnapshot(
      {this.notificationsEnabled = true,
      this.language = 'English',
      this.themeMode = ThemeMode.light,
      this.analyticsEnabled = false,
      this.dataSharingEnabled = false,
      this.biometricLockEnabled = false});
  final bool notificationsEnabled,
      analyticsEnabled,
      dataSharingEnabled,
      biometricLockEnabled;
  final String language;
  final ThemeMode themeMode;

  AppSettingsSnapshot copyWith(
          {bool? notificationsEnabled,
          String? language,
          ThemeMode? themeMode,
          bool? analyticsEnabled,
          bool? dataSharingEnabled,
          bool? biometricLockEnabled}) =>
      AppSettingsSnapshot(
          notificationsEnabled:
              notificationsEnabled ?? this.notificationsEnabled,
          language: language ?? this.language,
          themeMode: themeMode ?? this.themeMode,
          analyticsEnabled: analyticsEnabled ?? this.analyticsEnabled,
          dataSharingEnabled: dataSharingEnabled ?? this.dataSharingEnabled,
          biometricLockEnabled:
              biometricLockEnabled ?? this.biometricLockEnabled);

  Map<String, dynamic> toJson() => {
        'version': 1,
        'notifications': notificationsEnabled,
        'language': language,
        'theme': themeMode.name,
        'analytics': analyticsEnabled,
        'dataSharing': dataSharingEnabled,
        'biometricLock': biometricLockEnabled
      };
  factory AppSettingsSnapshot.fromJson(Map<String, dynamic> json) {
    _version(json);
    final language = json['language'] as String;
    if (!settingsLanguages.contains(language)) {
      throw const FormatException('Invalid language');
    }
    final theme = ThemeMode.values.where((mode) => mode.name == json['theme']);
    if (theme.isEmpty) throw const FormatException('Invalid theme');
    return AppSettingsSnapshot(
        notificationsEnabled: json['notifications'] as bool,
        language: language,
        themeMode: theme.single,
        analyticsEnabled: json['analytics'] as bool,
        dataSharingEnabled: json['dataSharing'] as bool,
        biometricLockEnabled: json['biometricLock'] as bool);
  }
  factory AppSettingsSnapshot.fromLegacy(Map<String, Object> values) =>
      AppSettingsSnapshot.fromJson({
        'version': 1,
        'notifications': values['settings_notifications'] ?? true,
        'language': values['settings_language'] ?? 'English',
        'theme': values['settings_theme'] ?? 'light',
        'analytics': values['settings_analytics'] ?? false,
        'dataSharing': values['settings_data_sharing'] ?? false,
        'biometricLock': values['settings_biometric_lock'] ?? false
      });
}

class FeatureSettingsSnapshot {
  const FeatureSettingsSnapshot(
      {this.period = false,
      this.sleep = false,
      this.workouts = true,
      this.insights = false});
  final bool period, sleep, workouts, insights;
  FeatureSettingsSnapshot copyWith(
          {bool? period, bool? sleep, bool? workouts, bool? insights}) =>
      FeatureSettingsSnapshot(
          period: period ?? this.period,
          sleep: sleep ?? this.sleep,
          workouts: workouts ?? this.workouts,
          insights: insights ?? this.insights);
  Map<String, dynamic> toJson() => {
        'version': 1,
        'period': period,
        'sleep': sleep,
        'workouts': workouts,
        'insights': insights
      };
  factory FeatureSettingsSnapshot.fromJson(Map<String, dynamic> json) {
    // Earlier versions stored the same fields without a version number.
    if (json.containsKey('version')) _version(json);
    return FeatureSettingsSnapshot(
        period: (json['period'] ?? false) as bool,
        sleep: (json['sleep'] ?? false) as bool,
        workouts: (json['workouts'] ?? true) as bool,
        insights: (json['insights'] ?? false) as bool);
  }
}

class CalendarSettingsSnapshot {
  CalendarSettingsSnapshot(
      {Set<CalendarKind> enabled = const {CalendarKind.sport},
      CalendarKind selected = CalendarKind.sport})
      : enabled = Set.unmodifiable(enabled),
        selected = enabled.contains(selected)
            ? selected
            : CalendarKind.values
                .firstWhere(enabled.contains, orElse: () => CalendarKind.sport);
  final Set<CalendarKind> enabled;
  final CalendarKind selected;
  CalendarSettingsSnapshot setEnabled(CalendarKind kind, bool value) {
    final updated = {...enabled};
    if (value) {
      updated.add(kind);
    } else {
      updated.remove(kind);
    }
    return CalendarSettingsSnapshot(enabled: updated, selected: selected);
  }

  CalendarSettingsSnapshot select(CalendarKind kind) => enabled.contains(kind)
      ? CalendarSettingsSnapshot(enabled: enabled, selected: kind)
      : this;
  Map<String, dynamic> toJson() => {
        'version': 1,
        'enabled': CalendarKind.values
            .where(enabled.contains)
            .map((kind) => kind.name)
            .toList(),
        'selected': selected.name
      };
  factory CalendarSettingsSnapshot.fromJson(Map<String, dynamic> json) {
    _version(json);
    final names = List<String>.from(json['enabled'] as List);
    final selected = json['selected'] as String;
    final valid = CalendarKind.values.map((kind) => kind.name).toSet();
    if (!names.every(valid.contains) || !valid.contains(selected)) {
      throw const FormatException('Invalid calendar mode');
    }
    return CalendarSettingsSnapshot(
        enabled: CalendarKind.values
            .where((kind) => names.contains(kind.name))
            .toSet(),
        selected:
            CalendarKind.values.firstWhere((kind) => kind.name == selected));
  }
  factory CalendarSettingsSnapshot.fromLegacy(
      List<String>? enabled, String? selected) {
    final kinds = CalendarKind.values
        .where((kind) =>
            enabled?.contains(kind.name) ?? kind == CalendarKind.sport)
        .toSet();
    return CalendarSettingsSnapshot(
        enabled: kinds,
        selected: CalendarKind.values.firstWhere(
            (kind) => kind.name == selected,
            orElse: () => CalendarKind.sport));
  }
}

void _version(Map<String, dynamic> json) {
  if (json['version'] != 1) {
    throw const FormatException('Unsupported settings version');
  }
}
