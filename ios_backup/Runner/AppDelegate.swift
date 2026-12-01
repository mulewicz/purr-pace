import Flutter
import UIKit
import CoreMotion

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let pedometer = CMPedometer()
  private var nativeChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    nativeChannel = FlutterMethodChannel(
      name: "health_tracker/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    nativeChannel?.setMethodCallHandler { [weak self] call, result in
      self?.handleNativeMethod(call, result: result)
    }
  }

  private func handleNativeMethod(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getDeviceStatus":
      UIDevice.current.isBatteryMonitoringEnabled = true
      let state: String
      switch UIDevice.current.batteryState {
      case .charging: state = "charging"
      case .full: state = "full"
      case .unplugged: state = "unplugged"
      default: state = "unknown"
      }
      result([
        "batteryLevel": UIDevice.current.batteryLevel,
        "batteryState": state,
        "lowPowerMode": ProcessInfo.processInfo.isLowPowerModeEnabled,
        "pedometerAvailable": CMPedometer.isStepCountingAvailable(),
      ])
    case "getPedometerToday":
      guard CMPedometer.isStepCountingAvailable() else {
        result(FlutterError(code: "UNAVAILABLE", message: "Pedometer is unavailable on this device.", details: nil))
        return
      }
      let start = Calendar.current.startOfDay(for: Date())
      pedometer.queryPedometerData(from: start, to: Date()) { data, error in
        if let error = error {
          result(FlutterError(code: "PEDOMETER_ERROR", message: error.localizedDescription, details: nil))
          return
        }
        guard let data = data else {
          result(FlutterError(code: "NO_DATA", message: "No pedometer data is available.", details: nil))
          return
        }
        result([
          "steps": data.numberOfSteps.intValue,
          "floorsAscended": data.floorsAscended?.intValue ?? 0,
          "distanceMeters": data.distance?.doubleValue ?? 0,
        ])
      }
    case "haptic":
      let arguments = call.arguments as? [String: Any]
      let pattern = arguments?["pattern"] as? String ?? "light"
      DispatchQueue.main.async {
        switch pattern {
        case "success":
          let generator = UINotificationFeedbackGenerator()
          generator.prepare()
          generator.notificationOccurred(.success)
        case "warning":
          let generator = UINotificationFeedbackGenerator()
          generator.prepare()
          generator.notificationOccurred(.warning)
        default:
          let generator = UIImpactFeedbackGenerator(style: .light)
          generator.prepare()
          generator.impactOccurred()
        }
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
