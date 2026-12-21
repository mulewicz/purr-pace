import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared/lifecycle_change_notifier.dart';
import '../../repositories/account_local_store.dart';

class AuthProvider extends LifecycleChangeNotifier {
  AuthProvider({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance {
    _subscription = _firebaseAuth.authStateChanges().listen(_onAuthChanged);
  }

  static const _setupKeyPrefix = 'auth_setup_complete_';

  final FirebaseAuth _firebaseAuth;
  late final StreamSubscription<User?> _subscription;
  int _authRevision = 0;
  int _dataRevision = 0;
  int get dataRevision => _dataRevision;
  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _setupComplete = false;
  String? _email;
  String? _userId;

  bool get isLoading => _isLoading;
  bool get hasAccount => _email != null;
  bool get isAuthenticated => _isAuthenticated;
  bool get setupComplete => _setupComplete;
  String? get email => _email;
  String? get localUserId => _userId;

  Future<void> _onAuthChanged(User? user) async {
    final revision = ++_authRevision;
    _userId = user?.uid;
    _email = user?.email;
    _isAuthenticated = user != null;
    if (user == null) {
      _setupComplete = false;
    } else {
      final preferences = await SharedPreferences.getInstance();
      if (isDisposed || revision != _authRevision) return;
      _setupComplete =
          preferences.getBool('$_setupKeyPrefix${user.uid}') ?? false;
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> register({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!normalizedEmail.contains('@')) return 'Enter a valid email address.';
    if (password.length < 8) {
      return 'Use at least 8 characters for your password.';
    }
    try {
      await _firebaseAuth.createUserWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (error) {
      return _messageFor(error);
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (error) {
      return _messageFor(error);
    }
  }

  Future<String?> sendPasswordReset({required String email}) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (error) {
      return _messageFor(error);
    }
  }

  Future<void> completeSetup() async {
    final userId = _userId;
    if (userId == null) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('$_setupKeyPrefix$userId', true);
    if (isDisposed || _userId != userId) return;
    _setupComplete = true;
    notifyListeners();
  }

  Future<void> signOut() => _firebaseAuth.signOut();

  Future<void> deleteLocalAccount() async {
    final userId = _userId;
    if (userId == null) return;
    // Wait for accepted writes before deleting, then discard the session scope.
    var cleared = false;
    try {
      await AccountLocalStore(userId: userId).clearAccount();
      cleared = true;
    } finally {
      // Also replace invalidated stores if removing a record failed midway.
      if (!isDisposed && userId == _userId) {
        if (cleared) _setupComplete = false;
        _dataRevision++;
        notifyListeners();
      }
    }
    if (isDisposed || userId != _userId) return;
    await signOut();
  }

  String _messageFor(FirebaseAuthException error) => switch (error.code) {
        'email-already-in-use' => 'An account with this email already exists.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Use at least 8 characters for your password.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Email or password is incorrect.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        _ => 'Could not complete sign-in. Try again.',
      };

  @override
  void dispose() {
    _authRevision++;
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
