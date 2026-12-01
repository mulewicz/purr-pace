import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativePedometerData {
  const NativePedometerData({
    required this.steps,
    required this.floorsAscended,
    required this.distanceMeters,
  });

  final int steps;
  final int floorsAscended;
  final double distanceMeters;
}

class NativeDeviceChannel {
  static const _channel = MethodChannel('health_tracker/native');

  static Future<Map<String, dynamic>?> deviceStatus() async {
    if ((kIsWeb || defaultTargetPlatform != TargetPlatform.iOS)) return null;
    try {
      final status = await _channel.invokeMapMethod<String, dynamic>(
        'getDeviceStatus',
      );
      return status;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<NativePedometerData?> pedometerToday() async {
    if ((kIsWeb || defaultTargetPlatform != TargetPlatform.iOS)) return null;
    try {
      final data = await _channel.invokeMapMethod<String, dynamic>(
        'getPedometerToday',
      );
      if (data == null) return null;
      return NativePedometerData(
        steps: (data['steps'] as num?)?.toInt() ?? 0,
        floorsAscended: (data['floorsAscended'] as num?)?.toInt() ?? 0,
        distanceMeters: (data['distanceMeters'] as num?)?.toDouble() ?? 0,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> haptic(String pattern) async {
    if ((kIsWeb || defaultTargetPlatform != TargetPlatform.iOS)) return;
    try {
      await _channel.invokeMethod<void>('haptic', {'pattern': pattern});
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
