import '../../models/account/user_profile.dart';
import '../../repositories/account_local_store.dart';
import '../../repositories/profile_repository.dart';
import '../shared/lifecycle_change_notifier.dart';

class ProfileProvider extends LifecycleChangeNotifier {
  ProfileProvider({ProfileRepository Function(String?)? repositoryFactory})
      : _repositoryFactory = repositoryFactory ?? _defaultRepository;
  static ProfileRepository _defaultRepository(String? userId) =>
      ProfileRepository(
        store: userId == null
            ? AccountLocalStore.guest()
            : AccountLocalStore(userId: userId),
      );
  static const List<String> avatars = profileAvatars;
  final ProfileRepository Function(String?) _repositoryFactory;
  UserProfile _profile = UserProfile();
  ProfileRepository? _repository;
  String? _userId;
  int _revision = 0;
  Future<void> _ready = Future<void>.value();
  Future<void> _pendingSave = Future<void>.value();
  Future<void> _pendingEdit = Future<void>.value();
  Future<void>? _editTail;
  String? _storageError;

  String get selectedAvatar => _profile.selectedAvatar;
  String get displayName => _profile.displayName;
  String get email => _profile.email;
  int? get age => _profile.age;
  int? get heightCm => _profile.heightCm;
  int? get weightKg => _profile.weightKg;
  List<String> get healthGoals => _profile.healthGoals;
  String? get activityLevel => _profile.activityLevel;
  String? get deviceChoice => _profile.deviceChoice;
  String? get userId => _userId;
  String? get storageError => _storageError;
  Future<void> get ready => _ready;

  Future<void> setUser(
      {required String? userId, String? displayName, String? email}) async {
    if (_userId == userId &&
        displayName == null &&
        email == null &&
        _repository != null &&
        _storageError == null) {
      return;
    }
    final revision = ++_revision;
    _editTail = null;
    _pendingEdit = Future<void>.value();
    _pendingSave = Future<void>.value();
    final repository = _repositoryFactory(userId);
    _repository = repository;
    _userId = userId;
    _profile = UserProfile(displayName: displayName ?? '', email: email ?? '');
    _storageError = null;
    _ready = _load(repository, revision);
    await _ready;
    if (isDisposed || revision != _revision) return;
    if (displayName != null || email != null) {
      _profile = _profile.copyWith(displayName: displayName, email: email);
      await _save(repository, _profile, revision);
    }
  }

  Future<void> _load(ProfileRepository repository, int revision) async {
    try {
      final profile = await repository.load();
      if (isDisposed || revision != _revision) return;
      _profile = profile;
      notifyListeners();
    } catch (_) {
      if (!isDisposed && revision == _revision) {
        _storageError = 'Saved profile could not be read. Try again.';
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> _save(
      ProfileRepository repository, UserProfile snapshot, int revision) async {
    final save = repository.save(snapshot);
    _pendingSave = save;
    try {
      await save;
      if (!isDisposed && revision == _revision) {
        _storageError = null;
        notifyListeners();
      }
    } catch (_) {
      if (!isDisposed && revision == _revision) {
        _storageError = 'Profile could not be saved. Try again.';
        notifyListeners();
      }
      rethrow;
    }
  }

  Future<void> _edit(UserProfile Function(UserProfile) edit) {
    final revision = _revision;
    Future<void> run() async {
      await _ready;
      if (isDisposed || revision != _revision) return;
      final repository = _repository ??= _repositoryFactory(_userId);
      final updated = edit(_profile);
      await _save(repository, updated, revision);
      if (isDisposed || revision != _revision) return;
      _profile = updated;
      notifyListeners();
    }

    final previous = _editTail;
    final operation = previous == null ? run() : previous.then((_) => run());
    _pendingEdit = operation;
    late final Future<void> handled;
    void done() {
      if (identical(_editTail, handled)) _editTail = null;
    }

    handled = operation.then<void>((_) => done(),
        onError: (Object _, StackTrace __) => done());
    _editTail = handled;
    return operation;
  }

  Future<void> selectAvatar(String avatar) async {
    if (!avatars.contains(avatar)) return;
    await _edit((profile) => profile.copyWith(selectedAvatar: avatar));
  }

  Future<void> saveOnboardingProfile(
      {required String name,
      required String email,
      required int age,
      required int heightCm,
      required int weightKg,
      required List<String> healthGoals,
      required String activityLevel,
      String? deviceChoice}) {
    final goals = List<String>.of(healthGoals);
    return _edit((profile) => profile.copyWith(
        displayName: name.trim(),
        email: email.trim(),
        age: age,
        heightCm: heightCm,
        weightKg: weightKg,
        healthGoals: goals,
        activityLevel: activityLevel,
        deviceChoice: deviceChoice));
  }

  Future<void> updatePersonalData(
          {required String name,
          required String email,
          required int age,
          required int heightCm,
          required int weightKg}) =>
      _edit((profile) => profile.copyWith(
          displayName: name.trim(),
          email: email.trim(),
          age: age,
          heightCm: heightCm,
          weightKg: weightKg));
  Future<void> updateHealthGoals(List<String> goals) {
    final snapshot = List<String>.of(goals);
    return _edit((profile) => profile.copyWith(healthGoals: snapshot));
  }

  Future<void> flush() async {
    await _ready;
    await _pendingEdit;
    await _pendingSave;
    await _repository?.flush();
  }
}
