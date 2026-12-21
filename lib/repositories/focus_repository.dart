import '../models/focus/focus_snapshot.dart';
import 'account_local_store.dart';
import 'json_snapshot_store.dart';

class FocusRepository {
  FocusRepository({required AccountLocalStore store})
      : _snapshots = JsonSnapshotStore<FocusSnapshot>(
            store: store,
            storageKey: storageKey,
            decode: FocusSnapshot.fromJson,
            encode: (state) => state.toJson());
  static const storageKey = 'focus_state_v2';
  final JsonSnapshotStore<FocusSnapshot> _snapshots;
  Future<FocusSnapshot?> load() => _snapshots.load();
  Future<void> save(FocusSnapshot state) => _snapshots.save(state);
  Future<void> flush() => _snapshots.flush();
}
