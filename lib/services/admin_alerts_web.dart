// ignore_for_file: deprecated_member_use

import 'dart:html' as html;

typedef AdminNotificationHandler = Future<void> Function(
  String method,
  Map<String, dynamic> payload,
);

const _soundData =
    'data:audio/wav;base64,UklGRnwHAABXQVZFZm10IBAAAAABAAEAoA8AAEAfAAACABAAZGF0YVgHAAAAAP8AzwF6/777C/wTAr4HRAVt+830afrmB2EO2AQf9PbuBv1PEPUSAAAM6xLsBwSQGcwTAfcj4pLtvg6ZIcMP8Oqb3O30VxkVIpsFAuMS4AAA7h/+HGX6692p5hMLZSMQFbvvKty77xAVZSMTC6nm691l+v4c7h8AABLgAuObBRUiVxnt9Jvc8OpFENYjRRDw6pvc7fRXGRUimwUC4xLgAADuH/4cZfrr3anmEwtlIxAVu+8q3LvvEBVlIxMLqebr3WX6/hzuHwAAEuAC45sFFSJXGe30m9zw6kUQ1iNFEPDqm9zt9FcZFSKbBQLjEuAAAO4f/hxl+uvdqeYTC2UjEBW77yrcu+8QFWUjEwup5uvdZfr+HO4fAAAS4ALjmwUVIlcZ7fSb3PDqRRDWI0UQ8Oqb3O30VxkVIpsFAuMS4AAA7h/+HGX6692p5hMLZSMQFbvvKty77xAVZSMTC6nm691l+v4c7h8AABLgAuObBRUiVxnt9Jvc8OpFENYjRRDw6pvc7fRXGRUimwUC4xLgAADuH/4cZfrr3anmEwtlIxAVu+8q3LvvEBVlIxMLqebr3WX6/hzuHwAAEuAC45sFFSJXGe30m9zw6kUQ1iNFEPDqm9zt9FcZFSKbBQLjEuAAAO4f/hxl+uvdqeYTC2UjEBW77yrcu+8QFWUjEwup5uvdZfr+HO4fAABj4JbjcAW4IBMYl/UV35/szg5BIHsOd+014Xr2ihWhHKcEOugj5gAAOhmdFq/7Geb/7DII1xkqD3P06ubG9FMOtxdPB4jvMOp4/PkRehMAACntL+8yAxYT8A0G+j7tDPVMCOsR+Afk9V3v6PpnC/8OaQLT8+nyAAB0DAQL7f278yL3wwOuC70G9fpA9Un75QWOCeECq/nS97b+YAa0BgAA7/nI+vMAdAXNA3T+Zvt5/coBlQN2AVH+hv1W/0QBXQErAGz/r/8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHgEAAKT8AACZBQAAKvgAABQKAACv8wAAjw4AADTvAAAKEwAAueoAAIQXAAA+5gAA/xsAAMPhAAB6IAAASN0AANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAANYjAAAq3AAA1iMAACrcAADWIwAAKtwAAHsjAAA93QAADCIAAKzeAACdIAAAG+AAAC4fAACK4QAAvx0AAPniAABQHAAAaOQAAOEaAADX5QAAchkAAEbnAAADGAAAtegAAJQWAAAk6gAAJRUAAJPrAAC2EwAAAu0AAEcSAABx7gAA2BAAAODvAABpDwAAT/EAAPoNAAC+8gAAiwwAAC30AAAcCwAAnPUAAK0JAAAL9wAAPggAAHr4AADPBgAA6fkAAGAFAABY+wAA8QMAAMf8AACCAgAANv4AABMBAACl/w==';

html.AudioElement? _audio;
bool _audioUnlocked = false;

bool get adminAlertsEnabled =>
    html.Notification.permission == 'granted' && _audioUnlocked;

Future<bool> restoreAdminAlerts() async {
  // 浏览器音频必须由用户手势解锁，不能仅凭已授权通知自动视为可播放。
  return adminAlertsEnabled;
}

Future<bool> enableAdminAlerts() async {
  if (!html.Notification.supported) return false;
  var permission = html.Notification.permission;
  if (permission != 'granted') {
    permission = await html.Notification.requestPermission();
  }
  if (permission != 'granted') return false;

  _audio ??= html.AudioElement(_soundData)..preload = 'auto';
  try {
    _audio!
      ..volume = 0.01
      ..currentTime = 0;
    await _audio!.play();
    _audio!
      ..pause()
      ..currentTime = 0
      ..volume = 0.85;
    _audioUnlocked = true;
  } catch (_) {
    _audioUnlocked = false;
  }
  return adminAlertsEnabled;
}

Future<void> playAdminAlertSound() async {
  if (!_audioUnlocked || _audio == null) return;
  try {
    _audio!
      ..pause()
      ..currentTime = 0
      ..volume = 0.85;
    await _audio!.play();
  } catch (_) {}
}

Future<void> stopAdminAlertSound() async {
  _audio?.pause();
  if (_audio != null) _audio!.currentTime = 0;
}

Future<void> setAdminAppBadge(int count) async {
  // 浏览器没有统一可靠的桌面图标角标 API；iOS/Android 原生端负责显示角标。
}

Future<String?> getAdminApnsToken() async => null;

Future<String> getAdminApnsEnvironment() async => 'web';

Future<Map<String, dynamic>?> getInitialAdminNotification() async => null;

void setAdminNotificationHandler(AdminNotificationHandler? handler) {}

void showAdminSystemNotification({
  required String title,
  required String body,
}) {
  if (html.Notification.permission != 'granted') return;
  html.Notification(title, body: body, icon: 'assets/icon/icon.png');
}
