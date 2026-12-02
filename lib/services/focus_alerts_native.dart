import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('health_tracker/native');

Future<void> _call(String method) async {
  if (defaultTargetPlatform != TargetPlatform.iOS) return;
  try {
    await _channel.invokeMethod<void>(method);
  } on PlatformException {
    return;
  } on MissingPluginException {
    return;
  }
}

Future<void> prepareFocusAlert() => _call('prepareFocusAlert');
Future<void> showFocusAlert() => _call('showFocusAlert');
Future<void> dismissFocusAlert() => _call('dismissFocusAlert');
