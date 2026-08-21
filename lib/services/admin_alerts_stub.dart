import 'package:flutter/services.dart';

typedef AdminNotificationHandler = Future<void> Function(
  String method,
  Map<String, dynamic> payload,
);

const _channel = MethodChannel('seaova/admin_notifications');
bool _alertsEnabled = false;
AdminNotificationHandler? _notificationHandler;

bool get adminAlertsEnabled => _alertsEnabled;

Future<bool> restoreAdminAlerts() async {
  try {
    _alertsEnabled =
        await _channel.invokeMethod<bool>('notificationStatus') ?? false;
  } catch (_) {
    _alertsEnabled = false;
  }
  return _alertsEnabled;
}

Future<bool> enableAdminAlerts() async {
  try {
    _alertsEnabled =
        await _channel.invokeMethod<bool>('requestNotificationPermission') ??
            false;
  } catch (_) {
    _alertsEnabled = false;
  }
  return _alertsEnabled;
}

Future<String?> getAdminApnsToken() async {
  try {
    return await _channel.invokeMethod<String>('getApnsToken');
  } catch (_) {
    return null;
  }
}

Future<String> getAdminApnsEnvironment() async {
  try {
    return await _channel.invokeMethod<String>('getApnsEnvironment') ??
        'sandbox';
  } catch (_) {
    return 'sandbox';
  }
}

Future<Map<String, dynamic>?> getInitialAdminNotification() async {
  try {
    final value =
        await _channel.invokeMethod<Object?>('getInitialNotification');
    if (value is Map) return Map<String, dynamic>.from(value);
  } catch (_) {}
  return null;
}

void setAdminNotificationHandler(AdminNotificationHandler? handler) {
  _notificationHandler = handler;
  _channel.setMethodCallHandler(handler == null
      ? null
      : (call) async {
          final arguments = call.arguments;
          final payload = arguments is Map
              ? Map<String, dynamic>.from(arguments)
              : <String, dynamic>{};
          await _notificationHandler?.call(call.method, payload);
        });
}

Future<void> playAdminAlertSound() async {
  try {
    await _channel.invokeMethod<void>('playAlertSound');
  } catch (_) {
    await SystemSound.play(SystemSoundType.alert);
  }
}

Future<void> stopAdminAlertSound() async {
  try {
    await _channel.invokeMethod<void>('stopAlertSound');
  } catch (_) {}
}

Future<void> setAdminAppBadge(int count) async {
  try {
    await _channel.invokeMethod<void>('setApplicationBadge', {
      'count': count < 0 ? 0 : count,
    });
  } catch (_) {}
}

void showAdminSystemNotification({
  required String title,
  required String body,
}) {}
