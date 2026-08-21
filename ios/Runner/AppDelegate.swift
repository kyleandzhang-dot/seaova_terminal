import Flutter
import UIKit
import UserNotifications
import AudioToolbox

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let notificationChannelName = "seaova/admin_notifications"
  private var notificationChannel: FlutterMethodChannel?
  private var pendingNotification: [String: Any]?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    UNUserNotificationCenter.current().delegate = self

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: notificationChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      notificationChannel = channel
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handleNotificationMethod(call, result: result)
      }
    }

    if let userInfo = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
      pendingNotification = normalize(userInfo)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handleNotificationMethod(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "notificationStatus":
      UNUserNotificationCenter.current().getNotificationSettings { settings in
        let enabled = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
        DispatchQueue.main.async {
          if enabled {
            UIApplication.shared.registerForRemoteNotifications()
          }
          result(enabled)
        }
      }

    case "requestNotificationPermission":
      UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
        DispatchQueue.main.async {
          if granted {
            UIApplication.shared.registerForRemoteNotifications()
          }
          if let error = error {
            result(FlutterError(code: "notification_permission", message: error.localizedDescription, details: nil))
          } else {
            result(granted)
          }
        }
      }

    case "getApnsToken":
      result(UserDefaults.standard.string(forKey: "seaova.apnsToken"))

    case "getApnsEnvironment":
#if DEBUG
      result("sandbox")
#else
      result("production")
#endif

    case "getInitialNotification":
      result(pendingNotification)
      pendingNotification = nil

    case "playAlertSound":
      AudioServicesPlaySystemSound(1007)
      result(nil)

    case "stopAlertSound":
      result(nil)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    UserDefaults.standard.set(token, forKey: "seaova.apnsToken")
    notificationChannel?.invokeMethod("apnsToken", arguments: [
      "device_token": token,
      "environment": apnsEnvironment()
    ])
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    notificationChannel?.invokeMethod("apnsError", arguments: ["message": error.localizedDescription])
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    let payload = normalize(notification.request.content.userInfo)
    notificationChannel?.invokeMethod("notificationReceived", arguments: payload)
    // 前台由Flutter展示强提醒弹窗，因此iOS只播放声音并更新角标，避免重复横幅。
    completionHandler([.sound, .badge])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let payload = normalize(response.notification.request.content.userInfo)
    if notificationChannel == nil {
      pendingNotification = payload
    } else {
      notificationChannel?.invokeMethod("notificationOpened", arguments: payload)
    }
    completionHandler()
  }

  private func apnsEnvironment() -> String {
#if DEBUG
    return "sandbox"
#else
    return "production"
#endif
  }

  private func normalize(_ userInfo: [AnyHashable: Any]) -> [String: Any] {
    var result: [String: Any] = [:]
    for (key, value) in userInfo {
      result[String(describing: key)] = value
    }
    return result
  }
}
