import 'dart:convert';
import 'account_local_store.dart';

/// Shared mechanics only: JSON, validation and retaining unreadable originals.
/// Each domain repository supplies its own typed decoder and storage key.
class JsonSnapshotStore<T> {
  JsonSnapshotStore(
      {required AccountLocalStore store,
      required this.storageKey,
      required T Function(Map<String, dynamic>) decode,
      required Map<String, dynamic> Function(T) encode})
      : _store = store,
        _decode = decode,
        _encode = encode;

  final AccountLocalStore _store;
  final String storageKey;
  final T Function(Map<String, dynamic>) _decode;
  final Map<String, dynamic> Function(T) _encode;
  String? _unreadable;
  String? _recoveryKey;

  Future<T?> load() async {
    final raw = await _store.readString(storageKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Invalid snapshot');
      }
      return _decode(json);
    } on FormatException {
      _rememberUnreadable(raw);
      rethrow;
    } on TypeError {
      _rememberUnreadable(raw);
      throw const FormatException('Invalid snapshot field type');
    }
  }

  void _rememberUnreadable(String raw) {
    _unreadable = raw;
    _recoveryKey ??=
        '${storageKey}_recovery_${DateTime.now().microsecondsSinceEpoch}';
  }

  Future<void> save(T state) async {
    final json = _encode(state);
    _decode(json); // Validate before enqueueing any write.
    final encoded = jsonEncode(json);
    final unreadable = _unreadable;
    await _store.writeStrings({
      if (unreadable != null) _recoveryKey!: unreadable,
      storageKey: encoded,
    });
    if (_unreadable == unreadable) _unreadable = null;
  }

  Future<void> flush() => _store.flush();
}
