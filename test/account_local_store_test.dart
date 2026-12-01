import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('accounts cannot read each other or unassigned device data', () async {
    SharedPreferences.setMockInitialValues({'focus_state_v2': 'legacy'});
    final alice = AccountLocalStore(userId: 'alice');
    final bob = AccountLocalStore(userId: 'bob');
    expect(await alice.readString('focus_state_v2'), isNull);
    await alice.writeString('focus_state_v2', 'alice');
    expect(await bob.readString('focus_state_v2'), isNull);
    expect(await alice.readString('focus_state_v2'), 'alice');
    expect((await SharedPreferences.getInstance()).getString('focus_state_v2'),
        'legacy');
  });

  test('writes keep order across separate instances of the same account',
      () async {
    final first = AccountLocalStore(userId: 'alice');
    final second = AccountLocalStore(userId: 'alice');
    await Future.wait([
      first.writeString('state', 'old'),
      second.writeString('state', 'new')
    ]);
    expect(await first.readString('state'), 'new');
  });

  test('list writes capture a snapshot before awaiting storage', () async {
    final store = AccountLocalStore(userId: 'alice');
    final list = ['sport'];
    final write = store.writeStringList('modules', list);
    list.add('work');
    await write;
    expect(await store.readStringList('modules'), ['sport']);
  });

  test('namespace cannot overlap for account IDs containing separators', () {
    expect(AccountLocalStore(userId: 'a/b').key('state'),
        isNot(AccountLocalStore(userId: 'a').key('b/state')));
  });

  test('explicit import preserves originals and current destination values',
      () async {
    SharedPreferences.setMockInitialValues(
        {'focus_state_v2': 'legacy', 'calendar_selected_module': 'work'});
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString('focus_state_v2', 'current');
    expect(await store.canImportLegacyData(), isTrue);
    await store.importLegacyData();
    expect(await store.readString('focus_state_v2'), 'current');
    expect(await store.readString('calendar_selected_module'), 'work');
    expect((await SharedPreferences.getInstance()).getString('focus_state_v2'),
        'legacy');
    await store.importLegacyData();
    expect(await store.readString('focus_state_v2'), 'current');
  });

  test('legacy data can be assigned to only one account', () async {
    SharedPreferences.setMockInitialValues({'focus_state_v2': 'legacy'});
    final alice = AccountLocalStore(userId: 'alice');
    final bob = AccountLocalStore(userId: 'bob');
    await alice.importLegacyData();
    expect(await bob.canImportLegacyData(), isFalse);
    await expectLater(bob.importLegacyData(), throwsStateError);
    // A rejected import must not block subsequent ordinary writes.
    await bob.writeString('focus_state_v2', 'bob');
    expect(await bob.readString('focus_state_v2'), 'bob');
  });

  test('clearing one account preserves other accounts and legacy records',
      () async {
    SharedPreferences.setMockInitialValues({
      'alice:profile_name': 'Alice',
      'bob:profile_name': 'Bob',
      'auth_setup_complete_alice': true,
      'auth_setup_complete_bob': true,
      'focus_state_v2': 'legacy',
      'unrelated': 'keep'
    });
    final alice = AccountLocalStore(userId: 'alice');
    final bob = AccountLocalStore(userId: 'bob');
    await alice.writeString('state', 'alice');
    await bob.writeString('state', 'bob');
    await alice.clearAccount();
    expect(await alice.readString('state'), isNull);
    expect(await bob.readString('state'), 'bob');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('alice:profile_name'), isNull);
    expect(prefs.getString('bob:profile_name'), 'Bob');
    expect(prefs.getBool('auth_setup_complete_bob'), isTrue);
    expect(prefs.getString('unrelated'), 'keep');
    expect(prefs.getString('focus_state_v2'), 'legacy');
  });
  test('guest scope cannot expose old device data', () async {
    SharedPreferences.setMockInitialValues(
        {'focus_state_v2': 'private legacy'});
    expect(
        await AccountLocalStore.guest().readString('focus_state_v2'), isNull);
  });
  test('late writes from deleted session cannot restore deleted data',
      () async {
    final old = AccountLocalStore(userId: 'deleted');
    await old.writeString('state', 'old');
    await old.clearAccount();
    await old.writeString('state', 'late');
    final fresh = AccountLocalStore(userId: 'deleted');
    expect(await fresh.readString('state'), isNull);
    await fresh.writeString('state', 'fresh');
    expect(await fresh.readString('state'), 'fresh');
  });
  test('deleting assigned legacy data prevents later resurrection', () async {
    SharedPreferences.setMockInitialValues({'focus_state_v2': 'legacy'});
    final store = AccountLocalStore(userId: 'owner');
    await store.importLegacyData();
    await store.clearAccount();
    final fresh = AccountLocalStore(userId: 'owner');
    expect(await fresh.canImportLegacyData(), isFalse);
    expect((await SharedPreferences.getInstance()).getString('focus_state_v2'),
        isNull);
  });
  test('batched writes capture values before an immediate read', () async {
    final store = AccountLocalStore(userId: 'batch');
    final values = {'recovery': 'old', 'state': 'new'};
    final write = store.writeStrings(values);
    values['state'] = 'changed-after-request';
    expect(await store.readString('state'), 'new');
    expect(await store.readString('recovery'), 'old');
    await write;
  });
}
