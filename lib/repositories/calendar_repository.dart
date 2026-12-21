import '../models/calendar/calendar_snapshot.dart';
import 'account_local_store.dart';
import 'json_snapshot_store.dart';

class CalendarRepository {
  CalendarRepository({required AccountLocalStore store})
      : _snapshots = JsonSnapshotStore<CalendarSnapshot>(
            store: store,
            storageKey: storageKey,
            decode: CalendarSnapshot.fromJson,
            encode: (state) => state.toJson());
  static const storageKey = 'calendar_feature_data_v1';
  final JsonSnapshotStore<CalendarSnapshot> _snapshots;

  Future<CalendarSnapshot?> load() async =>
      (await _snapshots.load())?.withoutSampleData();
  Future<void> save(CalendarSnapshot state) => _snapshots.save(state);
  Future<void> flush() => _snapshots.flush();
}
