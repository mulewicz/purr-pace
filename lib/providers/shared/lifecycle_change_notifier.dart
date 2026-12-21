import 'package:flutter/foundation.dart';

/// Suppresses notifications from asynchronous work after its owner is disposed.
/// Subclasses still release timers, streams and clients in their own dispose.
abstract class LifecycleChangeNotifier extends ChangeNotifier {
  bool _isDisposed = false;

  @protected
  bool get isDisposed => _isDisposed;

  @override
  void notifyListeners() {
    if (!_isDisposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
