part of '../main.dart';

abstract final class AdminPalette {
  // 极简高级灰白背景
  static const canvas = Color(0xfffafafa); 
  static const surface = Color(0xffffffff); 
  
  // 核心主色：深海军蓝灰，保持稳重但避免纯黑的生硬感
  static const primary = Color(0xff0f172a);
  
  // 墨色阶梯去彩色化，纯粹的灰度
  static const ink = Color(0xff0f172a);
  static const inkSoft = Color(0xff525252);
  static const muted = Color(0xff737373); 
  static const subtle = Color(0xffa3a3a3);
  
  // 极细且克制的分割线
  static const line = Color(0xffe5e5e5); 
  static const lineSoft = Color(0xfff5f5f5);
  
  // 错误红也降低饱和度，显得更沉稳
  static const error = Color(0xffdc2626); 
  
  // 彻底扁平化，不要任何多余阴影
  static const shadow = <BoxShadow>[]; 
}

class SeaovaAdminApp extends StatelessWidget {
  const SeaovaAdminApp({super.key, required this.session});
  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    const colors = ColorScheme.light(
      primary: AdminPalette.primary,
      onPrimary: Colors.white,
      primaryContainer: AdminPalette.surface,
      onPrimaryContainer: AdminPalette.ink,
      secondary: AdminPalette.primary,
      onSecondary: Colors.white,
      surface: AdminPalette.surface,
      onSurface: AdminPalette.ink,
      onSurfaceVariant: AdminPalette.muted,
      error: AdminPalette.error,
      onError: Colors.white,
      outline: AdminPalette.line,
      outlineVariant: AdminPalette.lineSoft,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Seaova Console',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colors,
        scaffoldBackgroundColor: AdminPalette.canvas,
        fontFamilyFallback: const ['PingFang SC', 'Noto Sans CJK SC'],
        textTheme: const TextTheme(
          headlineMedium: TextStyle(color: AdminPalette.ink, fontWeight: FontWeight.w700, letterSpacing: -0.5),
          titleLarge: TextStyle(color: AdminPalette.ink, fontWeight: FontWeight.w700, letterSpacing: -0.2),
          titleMedium: TextStyle(color: AdminPalette.ink, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(color: AdminPalette.ink, height: 1.5),
          bodyMedium: TextStyle(color: AdminPalette.inkSoft, height: 1.5),
          bodySmall: TextStyle(color: AdminPalette.muted, height: 1.5),
          labelLarge: TextStyle(color: AdminPalette.ink, fontWeight: FontWeight.w600, letterSpacing: 0),
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: AdminPalette.canvas,
          foregroundColor: AdminPalette.ink,
          surfaceTintColor: Colors.transparent,
          titleSpacing: 24, // 增加导航栏留白
          titleTextStyle: TextStyle(color: AdminPalette.ink, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.5),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: AdminPalette.surface,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8), // 圆角收缩到 8，更显干练锐利
            side: const BorderSide(color: AdminPalette.line, width: 1), // 边框改细为 1px
          ),
        ),
        dividerTheme: const DividerThemeData(color: AdminPalette.line, thickness: 1, space: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AdminPalette.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          hintStyle: const TextStyle(color: AdminPalette.subtle, fontSize: 14, fontWeight: FontWeight.w400),
          labelStyle: const TextStyle(color: AdminPalette.muted, fontSize: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AdminPalette.line, width: 1)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AdminPalette.line, width: 1)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AdminPalette.primary, width: 1)), // 聚焦时边框不加粗，仅变黑
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AdminPalette.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AdminPalette.line,
            disabledForegroundColor: AdminPalette.subtle,
            minimumSize: const Size(0, 48),
            elevation: 0,
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)), // 按钮同样使用锐利微圆角
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AdminPalette.ink,
            minimumSize: const Size(0, 48),
            backgroundColor: AdminPalette.surface,
            side: const BorderSide(color: AdminPalette.line, width: 1),
            textStyle: const TextStyle(fontWeight: FontWeight.w500),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: AdminPalette.surface,
          selectedColor: AdminPalette.ink, // 选中项也是纯粹的深墨色
          disabledColor: AdminPalette.lineSoft,
          side: const BorderSide(color: AdminPalette.line, width: 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)), // Tag 圆角进一步缩小
          labelStyle: const TextStyle(color: AdminPalette.inkSoft, fontSize: 13, fontWeight: FontWeight.w500),
          secondaryLabelStyle: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
          showCheckmark: false,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
      ),
      home: RootGate(session: session),
    );
  }
}

// ==========================================
// API 与 Session 逻辑保持原封不动
// ==========================================
class AdminSession extends ChangeNotifier {
  AdminSession(this.prefs) : token = prefs.getString('admin_token') ?? '';
  final SharedPreferences prefs;
  final String apiBase = _remoteApi;
  String token;
  bool get signedIn => token.isNotEmpty;
  ApiClient get api => ApiClient(() => apiBase, () => token, onUnauthorized: logout);
  Future<void> login(String nextToken) async { token = nextToken; await prefs.setString('admin_token', token); notifyListeners(); }
  Future<void> logout() async { token = ''; await prefs.remove('admin_token'); notifyListeners(); }
}

class ApiClient {
  ApiClient(this._base, this._token, {required this.onUnauthorized});
  final String Function() _base; final String Function() _token; final Future<void> Function() onUnauthorized;
  Future<dynamic> request(String method, String path, {Object? body}) async {
    final uri = Uri.parse('${_base()}$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (_token().isNotEmpty) headers['Authorization'] = 'Bearer ${_token()}';
    if (body != null) headers['Content-Type'] = 'application/json';
    late http.Response response; final encoded = body == null ? null : jsonEncode(body);
    switch (method) { case 'POST': response = await http.post(uri, headers: headers, body: encoded); break; case 'PUT': response = await http.put(uri, headers: headers, body: encoded); break; case 'PATCH': response = await http.patch(uri, headers: headers, body: encoded); break; case 'DELETE': response = await http.delete(uri, headers: headers, body: encoded); break; default: response = await http.get(uri, headers: headers); }
    if (response.statusCode == 401) { await onUnauthorized(); throw const ApiException('登录已失效，请重新登录'); }
    dynamic data; if (response.body.isNotEmpty) { try { data = jsonDecode(utf8.decode(response.bodyBytes)); } catch (_) { data = response.body; } }
    if (response.statusCode < 200 || response.statusCode >= 300) { final message = data is Map ? (data['detail'] ?? data['message'] ?? '请求失败').toString() : '请求失败（${response.statusCode}）'; throw ApiException(message); }
    return data;
  }
  Future<List<Map<String, dynamic>>> list(String path) async { final data = await request('GET', path); final raw = data is List ? data : (data is Map ? data['items'] : null); return (raw is List) ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : <Map<String, dynamic>>[]; }

  Future<dynamic> upload(String path, UploadAsset file, {String field = 'file', Map<String, String> fields = const {}}) async {
    final request = http.MultipartRequest('POST', Uri.parse('${_base()}$path'));
    request.headers['Accept'] = 'application/json';
    if (_token().isNotEmpty) request.headers['Authorization'] = 'Bearer ${_token()}';
    request.fields.addAll(fields);
    request.files.add(http.MultipartFile.fromBytes(field, file.bytes, filename: file.name));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 401) { await onUnauthorized(); throw const ApiException('登录已失效，请重新登录'); }
    dynamic data;
    if (response.body.isNotEmpty) { try { data = jsonDecode(utf8.decode(response.bodyBytes)); } catch (_) { data = response.body; } }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map ? (data['detail'] ?? data['message'] ?? '上传失败').toString() : '上传失败（${response.statusCode}）';
      throw ApiException(message);
    }
    return data;
  }
}

class UploadAsset {
  const UploadAsset({required this.name, required this.bytes});
  final String name;
  final Uint8List bytes;
}

class ApiException implements Exception { const ApiException(this.message); final String message; @override String toString() => message; }
class RootGate extends StatefulWidget { const RootGate({super.key, required this.session}); final AdminSession session; @override State<RootGate> createState() => _RootGateState(); }
class _RootGateState extends State<RootGate> { @override void initState() { super.initState(); widget.session.addListener(_refresh); } @override void dispose() { widget.session.removeListener(_refresh); super.dispose(); } void _refresh() => setState(() {}); @override Widget build(BuildContext context) => widget.session.signedIn ? AdminShell(session: widget.session) : LoginPage(session: widget.session); }

/// 表单页统一使用的键盘安全底部操作栏。
///
/// iOS 的数字/小数键盘通常没有“完成”键；键盘弹起时，这里会同时显示
/// “收起键盘”和主操作按钮，并把整块操作栏移动到键盘上方。
class KeyboardSafeActionBar extends StatelessWidget {
  const KeyboardSafeActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final keyboardHeight = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardVisible = keyboardHeight > 0;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: keyboardHeight),
      child: Material(
        color: AdminPalette.surface,
        elevation: 0,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AdminPalette.line)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (keyboardVisible)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                        icon: const Icon(Icons.keyboard_hide_rounded, size: 18),
                        label: const Text('完成输入'),
                      ),
                    ),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 两列表单在窄屏上自动改成单列，避免价格、库存等输入框被挤得过窄。
class ResponsiveFieldPair extends StatelessWidget {
  const ResponsiveFieldPair({
    super.key,
    required this.first,
    required this.second,
    this.breakpoint = 430,
    this.gap = 12,
  });

  final Widget first;
  final Widget second;
  final double breakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < breakpoint) {
            return Column(children: [first, SizedBox(height: gap), second]);
          }
          return Row(children: [
            Expanded(child: first),
            SizedBox(width: gap),
            Expanded(child: second),
          ]);
        },
      );
}

EdgeInsets mobileFormScrollPadding(BuildContext context) => EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 120,
    );
