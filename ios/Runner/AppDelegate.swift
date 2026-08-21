import Flutter
import UIKit
import UserNotifications
import AudioToolbox
import AVFoundation
import Security

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let notificationChannelName = "seaova/admin_notifications"
  private var notificationChannel: FlutterMethodChannel?
  private var pendingNotification: [String: Any]?
  private var alertPlayer: AVAudioPlayer?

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
      result(apnsEnvironment())

    case "getInitialNotification":
      result(pendingNotification)
      pendingNotification = nil

    case "playAlertSound":
      playBundledAlertSound()
      result(nil)

    case "stopAlertSound":
      alertPlayer?.stop()
      alertPlayer?.currentTime = 0
      result(nil)

    case "setApplicationBadge":
      let arguments = call.arguments as? [String: Any]
      let number = arguments?["count"] as? NSNumber
      setApplicationBadge(max(0, number?.intValue ?? 0), result: result)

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
    // 前台由 Flutter 弹窗和原生音频播放器发声；这里仅应用 APNs 角标，避免重复声音和横幅。
    completionHandler([.badge])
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
    if let task = SecTaskCreateFromSelf(nil),
       let environment = SecTaskCopyValueForEntitlement(
         task,
         "aps-environment" as CFString,
         nil
       ) as? String {
      return environment == "production" ? "production" : "sandbox"
    }
#if DEBUG
    return "sandbox"
#else
    return "production"
#endif
  }

  private func setApplicationBadge(_ count: Int, result: @escaping FlutterResult) {
    if #available(iOS 16.0, *) {
      UNUserNotificationCenter.current().setBadgeCount(count) { error in
        DispatchQueue.main.async {
          if let error = error {
            result(FlutterError(code: "badge_update", message: error.localizedDescription, details: nil))
          } else {
            result(nil)
          }
        }
      }
    } else {
      UIApplication.shared.applicationIconBadgeNumber = count
      result(nil)
    }
  }

  private func playBundledAlertSound() {
    let candidates = [
      ("seaova_admin_alert", "caf"),
      ("seaova_admin_alert", "wav"),
      ("seaova_admin_alert", "aiff")
    ]
    var soundURL: URL?
    for candidate in candidates {
      if let url = Bundle.main.url(forResource: candidate.0, withExtension: candidate.1) {
        soundURL = url
        break
      }
    }
    guard let url = soundURL else {
      AudioServicesPlaySystemSound(1007)
      return
    }
    do {
      try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
      try AVAudioSession.sharedInstance().setActive(true)
      alertPlayer = try AVAudioPlayer(contentsOf: url)
      alertPlayer?.prepareToPlay()
      alertPlayer?.play()
    } catch {
      AudioServicesPlaySystemSound(1007)
    }
  }

  private func normalize(_ userInfo: [AnyHashable: Any]) -> [String: Any] {
    var result: [String: Any] = [:]
    for (key, value) in userInfo {
      result[String(describing: key)] = value
    }
    return result
  }
}
