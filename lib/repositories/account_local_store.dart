import 'package:shared_preferences/shared_preferences.dart';

/// One immutable account namespace. A pending write cannot follow a user switch.
/// A null account addresses the old device-local data, for explicit import only.
class AccountLocalStore {
  AccountLocalStore({this.userId}) : _isGuest = false {
    _generation = _generations[key('')] ?? 0;
  }
  AccountLocalStore.guest()
      : userId = null,
        _isGuest = true {
    _generation = _generations[key('')] ?? 0;
  }

  final bool _isGuest;
  late final int _generation;
  static final Map<String, int> _generations = {};
  bool get _isCurrent => _generation == (_generations[key('')] ?? 0);

  final String? userId;
  static Future<void>? _tail;
  static bool _needsReload = false;
  static const _legacyOwnerKey = 'legacy_device_data_owner_v1';
  static const legacyKeys = [
    'calendar_feature_data_v1',
    'calendar_enabled_modules',
    'calendar_selected_module',
    'focus_state_v2',
  ];

  String key(String name) => _isGuest
      ? 'guest_v1/$name'
      : userId == null
          ? name
          : 'account_v1/${Uri.encodeComponent(userId!)}/$name';

  Future<T> _readValue<T>(T Function(SharedPreferences) read) =>
      _enqueue((preferences) async => read(preferences));

  Future<String?> readString(String name) =>
      _readValue((prefs) => prefs.getString(key(name)));
  Future<bool?> readBool(String name) =>
      _readValue((prefs) => prefs.getBool(key(name)));
  Future<List<String>?> readStringList(String name) =>
      _readValue((prefs) => prefs.getStringList(key(name)));

  /// Compatibility read for the old profile layout. The prefix is derived
  /// exclusively from this immutable account, never supplied by the caller.
  Future<Map<String, Object>> readLegacyProfileValues() {
    const names = [
      'selected_profile_avatar',
      'profile_name',
      'profile_email',
      'profile_age',
      'profile_height',
      'profile_weight',
      'profile_health_goals',
      'profile_activity_level',
      'profile_device_choice',
    ];
    final prefix = userId == null ? 'guest_' : '$userId:';
    return _readValue((prefs) => Map.unmodifiable({
          for (final name in names)
            if (prefs.get('$prefix$name') case final Object value)
              name: value is List<String>
                  ? List<String>.unmodifiable(value)
                  : value,
        }));
  }

  /// Compatibility read scoped to the immutable account, including guest data.
  Future<Map<String, Object>> readLegacyAppSettingsValues() {
    const names = [
      'settings_notifications',
      'settings_language',
      'settings_theme',
      'settings_analytics',
      'settings_data_sharing',
      'settings_biometric_lock'
    ];
    final prefix = userId == null ? 'guest_' : '$userId:';
    return _readValue((prefs) => Map.unmodifiable({
          for (final name in names)
            if (prefs.get('$prefix$name') case final Object value) name: value
        }));
  }

  Future<void> writeString(String name, String value) => _write((prefs) async {
        await _checked(prefs.setString(key(name), value));
      });

  /// Queue the complete operation immediately, including recovery metadata.
  /// Subsequent reads and account deletion wait for every accepted snapshot.
  Future<void> writeStrings(Map<String, String> values) {
    final snapshot = Map<String, String>.of(values);
    return _write((prefs) async {
      for (final entry in snapshot.entries) {
        await _checked(prefs.setString(key(entry.key), entry.value));
      }
    });
  }

  Future<void> writeBool(String name, bool value) => _write((prefs) async {
        await _checked(prefs.setBool(key(name), value));
      });
  Future<void> writeStringList(String name, List<String> value) {
    final snapshot = List<String>.of(value);
    return _write((prefs) async {
      await _checked(prefs.setStringList(key(name), snapshot));
    });
  }

  Future<void> _write(Future<void> Function(SharedPreferences) action) {
    if (!_isCurrent) return Future<void>.value();
    return _enqueue(action);
  }

  Future<void> flush() => _tail ?? Future<void>.value();

  static Future<void> _checked(Future<bool> operation) async {
    if (!await operation) throw StateError('Local data could not be saved.');
  }

  static Future<T> _enqueue<T>(Future<T> Function(SharedPreferences) action) {
    Future<T> run() async {
      final preferences = await SharedPreferences.getInstance();
      if (_needsReload) {
        await preferences.reload();
        _needsReload = false;
      }
      try {
        return await action(preferences);
      } catch (_) {
        _needsReload = true;
        try {
          await preferences.reload();
          _needsReload = false;
        } catch (_) {
          // Keep the original write error if refreshing the cache also fails.
        }
        rethrow;
      }
    }

    final pending = _tail;
    final next = pending == null ? run() : pending.then((_) => run());
    // Drop the completed tail. Besides avoiding retained callbacks, this keeps
    // storage independent of an already-disposed widget/test event loop.
    late final Future<void> handled;
    void done() {
      if (identical(_tail, handled)) _tail = null;
    }

    handled = next.then<void>((_) => done(),
        onError: (Object _, StackTrace __) => done());
    _tail = handled;
    return next;
  }

  Future<bool> canImportLegacyData() {
    if (userId == null) return Future<bool>.value(false);
    return _readValue((prefs) {
      final owner = prefs.getString(_legacyOwnerKey);
      return (owner == null || owner == userId) &&
          legacyKeys.any((name) =>
              prefs.containsKey(name) && !prefs.containsKey(key(name)));
    });
  }

  /// Explicit, repeatable import: retain originals and never overwrite new data.
  /// Reserve ownership before copying so a partial failure can only be retried
  /// by the same account, never silently copied to a second user.
  Future<void> importLegacyData() => _enqueue((prefs) async {
        if (!_isCurrent) throw StateError('The account session has changed.');
        final uid = userId;
        if (uid == null) throw StateError('Sign in before importing data.');
        final owner = prefs.getString(_legacyOwnerKey);
        if (owner != null && owner != uid) {
          throw StateError(
              'Previous data has already been assigned to another account.');
        }
        await _checked(prefs.setString(_legacyOwnerKey, uid));
        for (final name in legacyKeys) {
          if (prefs.containsKey(key(name))) continue;
          final value = prefs.get(name);
          if (value is String) {
            await _checked(prefs.setString(key(name), value));
          } else if (value is List<String>) {
            await _checked(prefs.setStringList(key(name), List.of(value)));
          }
        }
      });

  /// Remove only this account, including its older profile/settings keys.
  /// Keep other accounts, unrelated preferences and unassigned legacy records.
  Future<void> clearAccount() {
    if (userId == null) {
      return Future<void>.error(StateError('No signed-in account.'));
    }
    // Invalidate stores held by old providers before awaiting anything.
    _generations[key('')] = (_generations[key('')] ?? 0) + 1;
    return _enqueue((prefs) async {
      final uid = userId;
      if (uid == null) throw StateError('No signed-in account.');
      const olderKeys = [
        'selected_profile_avatar',
        'profile_name',
        'profile_email',
        'profile_age',
        'profile_height',
        'profile_weight',
        'profile_health_goals',
        'profile_activity_level',
        'profile_device_choice',
        'settings_notifications',
        'settings_language',
        'settings_theme',
        'settings_analytics',
        'settings_data_sharing',
        'settings_biometric_lock',
      ];
      final ownedKeys = {
        ...prefs.getKeys().where((name) => name.startsWith(key(''))),
        for (final name in olderKeys) '$uid:$name',
        'auth_setup_complete_$uid',
        if (prefs.getString(_legacyOwnerKey) == uid) ...legacyKeys,
      };
      for (final name in ownedKeys) {
        await _checked(prefs.remove(name));
      }
    });
  }
}
