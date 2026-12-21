import '../../repositories/settings_repository.dart';
import 'lifecycle_change_notifier.dart';

/// Serializes complete settings snapshots and only publishes confirmed writes.
/// Accepted changes retain their repository even after their UI is disposed.
class StoredSettingsController<T> extends LifecycleChangeNotifier {
  StoredSettingsController(
      {required SettingsRepository<T> repository,
      required T initialValue,
      required String label})
      : _repository = repository,
        _value = initialValue,
        _label = label {
    ready = _load();
  }
  final SettingsRepository<T> _repository;
  final String _label;
  T _value;
  T get value => _value;
  late Future<void> ready;
  Future<void>? _tail;
  Future<void> _pending = Future<void>.value();
  bool _loadFailed = false;
  bool _isLoading = true;
  String? _storageError;
  T Function(T)? _failedEdit;
  bool get isLoading => _isLoading;
  String? get storageError => _storageError;

  Future<void> _load() async {
    try {
      _value = await _repository.load();
      _loadFailed = false;
      _storageError = null;
    } catch (_) {
      _loadFailed = true;
      _storageError = '$_label could not be loaded. Try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> change(T Function(T) edit) {
    if (isDisposed) return Future<void>.value();
    final loading = ready;
    Future<void> run() async {
      await loading;
      if (_loadFailed) {
        throw StateError('Reload saved settings before editing.');
      }
      try {
        final updated = edit(_value);
        if (identical(updated, _value)) return;
        await _repository.save(updated);
        _value = updated;
        _failedEdit = null;
        _storageError = null;
        notifyListeners();
      } catch (_) {
        _failedEdit = edit;
        _storageError = '$_label could not be saved. Try again.';
        notifyListeners();
        rethrow;
      }
    }

    final previous = _tail;
    final operation = previous == null ? run() : previous.then((_) => run());
    _pending = operation;
    late final Future<void> handled;
    void done() {
      if (identical(_tail, handled)) _tail = null;
    }

    handled = operation.then<void>((_) => done(),
        onError: (Object _, StackTrace __) => done());
    _tail = handled;
    return operation;
  }

  Future<void> retryStorage() async {
    if (isDisposed) return;
    await _tail;
    await ready;
    if (isDisposed) return;
    if (_loadFailed) {
      _isLoading = true;
      notifyListeners();
      ready = _load();
      await ready;
      if (_loadFailed) throw StateError('Settings could not be reloaded.');
      _pending = Future<void>.value();
      return;
    }
    final edit = _failedEdit;
    if (edit != null) {
      await change(edit);
    } else {
      await _repository.flush();
    }
  }

  Future<void> flush() async {
    await ready;
    if (_loadFailed) throw StateError('Settings could not be loaded.');
    await _pending;
    await _repository.flush();
  }
}
