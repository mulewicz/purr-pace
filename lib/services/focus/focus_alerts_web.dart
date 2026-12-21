import 'dart:js_interop';

import 'package:web/web.dart' as web;

const _tag = 'focus-return';
Future<web.ServiceWorkerRegistration>? _registration;

Future<void> prepareFocusAlert() async {
  try {
    if (web.Notification.permission == 'default') {
      await web.Notification.requestPermission().toDart;
    }
    if (web.Notification.permission != 'granted') return;
    final script = Uri.base.resolve('focus-alert-worker.js');
    final scope = Uri.base.resolve('focus-alerts/');
    await (_registration ??= web.window.navigator.serviceWorker
        .register(script.toString().toJS,
            web.RegistrationOptions(scope: scope.toString()))
        .toDart);
  } catch (_) {
    _registration = null;
  }
}

Future<void> showFocusAlert() async {
  try {
    final registration = await _registration;
    if (registration == null) return;
    await registration
        .showNotification(
          'Come back to save your cat!',
          web.NotificationOptions(
            body: 'You have 5 seconds before the aliens take your cat.',
            tag: _tag,
          ),
        )
        .toDart;
  } catch (_) {
    // The focus rule still runs when notifications are unavailable.
  }
}

Future<void> dismissFocusAlert() async {
  try {
    final registration = await _registration;
    if (registration == null) return;
    final notifications = await registration
        .getNotifications(web.GetNotificationOptions(tag: _tag))
        .toDart;
    for (final notification in notifications.toDart) {
      notification.close();
    }
  } catch (_) {
    // No notification to dismiss.
  }
}
