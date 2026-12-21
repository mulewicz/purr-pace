import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/models/account/user_profile.dart';
import 'package:health_tracker_ui/providers/account/profile_provider.dart';
import 'package:health_tracker_ui/repositories/account_local_store.dart';
import 'package:health_tracker_ui/repositories/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingProfileStore extends AccountLocalStore {
  _FailingProfileStore() : super(userId: 'alice');
  bool fail = false;
  @override
  Future<void> writeStrings(Map<String, String> values) => fail
      ? Future<void>.error(StateError('Write failed'))
      : super.writeStrings(values);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('legacy profile is loaded and subsequent writes use one snapshot',
      () async {
    SharedPreferences.setMockInitialValues({
      'alice:profile_name': 'Alice',
      'alice:profile_email': 'alice@example.com',
      'alice:profile_age': 30,
      'alice:profile_height': 170,
      'alice:profile_weight': 60,
      'alice:profile_health_goals': ['Sleep'],
      'alice:profile_activity_level': 'Active',
      'alice:profile_device_choice': 'iPhone'
    });
    final store = AccountLocalStore(userId: 'alice');
    final repository = ProfileRepository(store: store);
    final old = await repository.load();
    expect(old.displayName, 'Alice');
    expect(old.age, 30);
    expect(old.healthGoals, ['Sleep']);
    await repository.save(old.copyWith(
        displayName: 'Updated', selectedAvatar: profileAvatars[1]));
    final restored = await ProfileRepository(store: store).load();
    expect(restored.displayName, 'Updated');
    expect(restored.age, 30);
    expect(restored.deviceChoice, 'iPhone');
    expect(
        (await SharedPreferences.getInstance()).getString('alice:profile_name'),
        'Alice');
    expect(await store.readString(ProfileRepository.storageKey), isNotNull);
  });
  test('legacy and new profiles remain isolated between accounts', () async {
    SharedPreferences.setMockInitialValues({
      'alice:profile_name': 'Alice',
      'bob:profile_name': 'Bob',
      'guest_profile_name': 'Guest'
    });
    final alice = ProfileRepository(store: AccountLocalStore(userId: 'alice'));
    await alice.save((await alice.load()).copyWith(displayName: 'Alice new'));
    expect(
        (await ProfileRepository(store: AccountLocalStore(userId: 'bob'))
                .load())
            .displayName,
        'Bob');
    expect(
        (await ProfileRepository(store: AccountLocalStore.guest()).load())
            .displayName,
        'Guest');
  });
  test('profile and caller lists are immutable snapshots', () async {
    final goals = ['Sleep'];
    final profile = UserProfile(healthGoals: goals);
    goals.clear();
    expect(profile.healthGoals, ['Sleep']);
    expect(() => profile.healthGoals.clear(), throwsUnsupportedError);
    final provider = ProfileProvider();
    addTearDown(provider.dispose);
    await provider.setUser(userId: 'alice');
    final updates = ['Steps'];
    final write = provider.updateHealthGoals(updates);
    updates.clear();
    await write;
    expect(provider.healthGoals, ['Steps']);
  });
  test('failed snapshot save keeps the last persisted profile', () async {
    final store = _FailingProfileStore();
    final repository = ProfileRepository(store: store);
    await repository.save(UserProfile(displayName: 'Saved'));
    store.fail = true;
    await expectLater(
        repository.save(UserProfile(displayName: 'Unsaved')), throwsStateError);
    expect((await repository.load()).displayName, 'Saved');
    store.fail = false;
    await repository.save(UserProfile(displayName: 'Retry'));
    expect((await repository.load()).displayName, 'Retry');
  });
  test('cleared account cannot be resurrected by an old profile repository',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    final repository = ProfileRepository(store: store);
    await repository.save(UserProfile(displayName: 'Alice'));
    await store.clearAccount();
    await repository.save(UserProfile(displayName: 'Late'));
    expect(
        (await ProfileRepository(store: AccountLocalStore(userId: 'alice'))
                .load())
            .displayName,
        isEmpty);
  });
  test(
      'malformed snapshot is rejected and archived before explicit replacement',
      () async {
    final store = AccountLocalStore(userId: 'alice');
    await store.writeString(ProfileRepository.storageKey, '{broken');
    final repository = ProfileRepository(store: store);
    await expectLater(repository.load(), throwsFormatException);
    expect(await store.readString(ProfileRepository.storageKey), '{broken');
    await repository.save(UserProfile(displayName: 'Recovered'));
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((key) =>
        key.startsWith(store.key('${ProfileRepository.storageKey}_recovery_')));
    expect(keys, hasLength(1));
    expect(prefs.getString(keys.single), '{broken');
    expect((await repository.load()).displayName, 'Recovered');
  });
  test('rapid profile edits persist the latest complete record', () async {
    final provider = ProfileProvider();
    addTearDown(provider.dispose);
    await provider.setUser(userId: 'alice');
    await Future.wait([
      provider.updatePersonalData(
          name: 'Alice',
          email: 'alice@example.com',
          age: 30,
          heightCm: 170,
          weightKg: 60),
      provider.selectAvatar(profileAvatars[2]),
      provider.updateHealthGoals(['Steps'])
    ]);
    await provider.flush();
    final restored = ProfileProvider();
    addTearDown(restored.dispose);
    await restored.setUser(userId: 'alice');
    expect(restored.displayName, 'Alice');
    expect(restored.selectedAvatar, profileAvatars[2]);
    expect(restored.healthGoals, ['Steps']);
    expect(restored.age, 30);
  });
  test('failed provider edit is not published or carried into another edit',
      () async {
    final store = _FailingProfileStore();
    final provider = ProfileProvider(
        repositoryFactory: (_) => ProfileRepository(store: store));
    addTearDown(provider.dispose);
    await provider.setUser(userId: 'alice', displayName: 'Saved');
    store.fail = true;
    await expectLater(
        provider.updatePersonalData(
            name: 'Unsaved',
            email: 'alice@example.com',
            age: 30,
            heightCm: 170,
            weightKg: 60),
        throwsStateError);
    expect(provider.displayName, 'Saved');
    store.fail = false;
    await provider.selectAvatar(profileAvatars[1]);
    expect(provider.displayName, 'Saved');
    expect((await ProfileRepository(store: store).load()).displayName, 'Saved');
  });
}
