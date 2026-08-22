import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'services/admin_alerts.dart';

part 'core/app_core.dart';
part 'pages/auth_shell_pages.dart';
part 'pages/commerce_pages.dart';
part 'pages/management_pages.dart';

part 'widgets/common_widgets.dart';

const _remoteApi = 'https://seafood-api.freedreamky.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 进入 App 即视为管理员已经看到通知，桌面角标立即清零。
  // 业务待处理数量仍由后台数据单独展示，不与系统角标绑定。
  await setAdminAppBadge(0);
  final prefs = await SharedPreferences.getInstance();
  runApp(SeaovaAdminApp(session: AdminSession(prefs)));
}
