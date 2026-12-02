import CoreMotion
import Flutter
import UIKit
import UserNotifications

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
    let registry = engineBridge.pluginRegistry
    GeneratedPluginRegistrant.register(with: registry)
    guard let registrar = registry.registrar(forPlugin: "NativeDeviceChannel") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "health_tracker/native",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handleNativeCall(call, result: result)
    }
    nativeChannel = channel
  }

  private func handleNativeCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getDeviceStatus":
      result([
        "model": UIDevice.current.model,
        "systemName": UIDevice.current.systemName,
        "systemVersion": UIDevice.current.systemVersion,
      ])
    case "getPedometerToday":
      getPedometerToday(result: result)
    case "prepareFocusAlert":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in
        DispatchQueue.main.async { result(nil) }
      }
    case "showFocusAlert":
      let content = UNMutableNotificationContent()
      content.title = "Come back to save your cat!"
      content.body = "You have 5 seconds before the aliens take your cat."
      content.sound = .default
      UNUserNotificationCenter.current().add(
        UNNotificationRequest(identifier: "focus-return", content: content, trigger: nil)
      ) { _ in
        DispatchQueue.main.async { result(nil) }
      }
    case "dismissFocusAlert":
      let center = UNUserNotificationCenter.current()
      center.removePendingNotificationRequests(withIdentifiers: ["focus-return"])
      center.removeDeliveredNotifications(withIdentifiers: ["focus-return"])
      result(nil)
    case "haptic":
      let pattern = (call.arguments as? [String: Any])?["pattern"] as? String
      let generator: UIImpactFeedbackGenerator
      switch pattern {
      case "success":
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        result(nil)
        return
      case "heavy":
        generator = UIImpactFeedbackGenerator(style: .heavy)
      default:
        generator = UIImpactFeedbackGenerator(style: .light)
      }
      generator.prepare()
      generator.impactOccurred()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func getPedometerToday(result: @escaping FlutterResult) {
    guard CMPedometer.isStepCountingAvailable() else {
      result(FlutterError(code: "unavailable", message: "Step counting is unavailable on this device.", details: nil))
      return
    }
    let startOfDay = Calendar.current.startOfDay(for: Date())
    pedometer.queryPedometerData(from: startOfDay, to: Date()) { data, error in
      DispatchQueue.main.async {
        if let error {
          result(FlutterError(code: "pedometer", message: error.localizedDescription, details: nil))
          return
        }
        guard let data else {
          result(FlutterError(code: "no_data", message: "No motion data is available.", details: nil))
          return
        }
        result([
          "steps": data.numberOfSteps.intValue,
          "floorsAscended": data.floorsAscended?.intValue ?? 0,
          "distanceMeters": data.distance?.doubleValue ?? 0,
        ])
      }
    }
  }
}
