import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let notificationPresentation = ReportNotificationPresentation()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = notificationPresentation
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "campus_report/report_notifications",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "show" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: String],
            let id = arguments["id"], let status = arguments["status"] else {
        result(FlutterError(
          code: "INVALID_REPORT", message: "A report ID and status are required.", details: nil
        ))
        return
      }
      self?.showReportUpdate(id: id, status: status)
      result(nil)
    }
  }

  private func showReportUpdate(id: String, status: String) {
    let center = UNUserNotificationCenter.current()
    let content = UNMutableNotificationContent()
    content.title = "CampusReport"
    content.body = "Laporan \(id) · \(status)"
    content.sound = .default

    let request = UNNotificationRequest(
      identifier: "report-\(id)-\(status)", content: content, trigger: nil
    )
    center.getNotificationSettings { settings in
      switch settings.authorizationStatus {
      case .authorized, .provisional, .ephemeral:
        center.add(request) { _ in }
      case .notDetermined:
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          if granted {
            center.add(request) { _ in }
          }
        }
      case .denied:
        break
      @unknown default:
        break
      }
    }
  }
}

private final class ReportNotificationPresentation: NSObject, UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .list, .sound])
  }
}
