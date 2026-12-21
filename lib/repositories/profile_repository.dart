import '../models/account/user_profile.dart';
import 'account_local_store.dart';
import 'json_snapshot_store.dart';

class ProfileRepository {
  ProfileRepository({required AccountLocalStore store})
      : _store = store,
        _snapshots = JsonSnapshotStore<UserProfile>(
            store: store,
            storageKey: storageKey,
            decode: UserProfile.fromJson,
            encode: (profile) => profile.toJson());
  static const storageKey = 'profile_state_v1';
  final AccountLocalStore _store;
  final JsonSnapshotStore<UserProfile> _snapshots;

  Future<UserProfile> load() async =>
      await _snapshots.load() ??
      UserProfile.fromLegacy(await _store.readLegacyProfileValues());
  Future<void> save(UserProfile profile) => _snapshots.save(profile);
  Future<void> flush() => _snapshots.flush();
}
