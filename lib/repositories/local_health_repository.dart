import 'dart:convert';

import '../models/health/local_health_state.dart';
import 'account_local_store.dart';

class LocalHealthRead {
  const LocalHealthRead(this.state, {this.hadInvalidData = false});
  final LocalHealthState state;
  final bool hadInvalidData;
}

/// Persist a complete, versioned snapshot in the immutable account namespace.
class LocalHealthRepository {
  LocalHealthRepository({required AccountLocalStore store}) : _store = store;
  static const storageKey = 'local_health_state_v1';
  final AccountLocalStore _store;
  String? _invalidData;
  String? _recoveryKey;

  Future<LocalHealthRead> load() async {
    final raw = await _store.readString(storageKey);
    if (raw == null) return LocalHealthRead(LocalHealthState());
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid local health snapshot');
      }
      return LocalHealthRead(LocalHealthState.fromJson(decoded));
    } on FormatException {
      // Keep the exact original. Before any replacement write, archive it in
      // this same account so corrupt data is never silently overwritten.
      _invalidData = raw;
      _recoveryKey ??=
          '${storageKey}_recovery_${DateTime.now().microsecondsSinceEpoch}';
      return LocalHealthRead(LocalHealthState(), hadInvalidData: true);
    }
  }

  Future<void> save(LocalHealthState state) async {
    // Encode synchronously: later edits cannot change this queued write.
    final json = state.toJson();
    LocalHealthState.fromJson(json);
    final encoded = jsonEncode(json);
    final invalid = _invalidData;
    await _store.writeStrings({
      if (invalid != null) _recoveryKey!: invalid,
      storageKey: encoded,
    });
    if (_invalidData == invalid) _invalidData = null;
  }

  Future<void> flush() => _store.flush();
}
