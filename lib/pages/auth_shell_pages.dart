part of '../main.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.session});
  final AdminSession session;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final otp = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> _sendOtp() async {
    if (email.text.trim().isEmpty) return _fail('请输入管理员邮箱');
    await _run(() async {
      await widget.session.api.request('POST', '/api/auth/send-otp', body: {'email': email.text.trim()});
      if (mounted) showMessage(context, '验证码已发送，请查收邮箱');
    });
  }

  Future<void> _verify() async {
    if (email.text.trim().isEmpty || otp.text.trim().isEmpty) return _fail('请填写邮箱和验证码');
    await _run(() async {
      final data = await widget.session.api.request('POST', '/api/auth/verify-otp', body: {
        'email': email.text.trim(),
        'otp': otp.text.trim(),
      });
      final token = data is Map ? data['token']?.toString() : null;
      if (token == null || token.isEmpty) throw const ApiException('登录返回中没有 token');
      await widget.session.login(token);
    });
  }

  void _fail(String value) => setState(() => error = value);

  Future<void> _run(Future<void> Function() action) async {
    setState(() { busy = true; error = null; });
    try {
      await action();
    } catch (e) {
      _fail(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminPalette.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 64),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/icon/icon.png',
                          width: 88,
                          height: 88,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const SizedBox.square(
                            dimension: 72,
                            child: Icon(Icons.water_outlined, size: 34, color: AdminPalette.ink),
                          ),
                        ),
                      ),
                      const SizedBox(height: 54),
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(hintText: '管理员邮箱'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: otp,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        maxLength: 6,
                        onSubmitted: (_) { if (!busy) _verify(); },
                        decoration: InputDecoration(
                          hintText: '验证码',
                          counterText: '',
                          suffixIcon: TextButton(
                            onPressed: busy ? null : _sendOtp,
                            child: const Text('发送', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                      ),
                      if (error != null)
                        Padding(padding: const EdgeInsets.only(top: 14), child: Text(error!, style: const TextStyle(color: AdminPalette.error, fontSize: 12, height: 1.5))),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: busy ? null : _verify,
                        child: busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white)) : const Text('登录'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// 单一 AI 聊天入口 (取代原有的 AdminShell 和 Dashboard)
// ---------------------------------------------------------

// ---------------------------------------------------------
// 真正对标 ChatGPT / DeepSeek 的极简对话流
// ---------------------------------------------------------

// ---------------------------------------------------------
// 极简对话流 (去除顶部冗余数据)
// ---------------------------------------------------------

const _portalLinks = [
  _PortalLink('批发端', 'https://b2b.seaova.shop', Icons.storefront_outlined),
  _PortalLink('零售端', 'https://seaova.shop', Icons.shopping_bag_outlined),
  _PortalLink('配送端', 'https://deliver.seaova.shop/', Icons.local_shipping_outlined),
];

class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.session});
  final AdminSession session;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell>
    with WidgetsBindingObserver {
  final shellKey = GlobalKey<ScaffoldState>();
  final input = TextEditingController();
  final scroll = ScrollController();
  late final String aiConversationId;
  final messages = <_AiMessage>[
    const _AiMessage(role: _AiRole.assistant, text: '有什么问题都可以问我哦。\n例如：昨天有多少订单？今天还有哪些订单待处理？'),
  ];
  
  bool sending = false;
  bool hasText = false;
  bool summaryLoading = true;
  bool alertsEnabled = adminAlertsEnabled;
  bool notificationSeeded = false;
  bool notificationPolling = false;
  bool alertDialogOpen = false;
  bool aiSessionExpiring = false;
  int aiIdleSeconds = 1800;
  DateTime? aiLastActivityAt;
  int todayOrders = 0;
  int pendingOrders = 0;
  int processingOrders = 0;
  int pendingRecharges = 0;
  int pendingWithdrawals = 0;
  double todayRevenue = 0;
  Timer? notificationTimer;
  Timer? aiSessionTimer;
  Timer? alertSoundTimer;
  Timer? notificationReconnectTimer;
  Timer? notificationPingTimer;
  StreamSubscription<dynamic>? notificationSocketSubscription;
  WebSocketChannel? notificationSocket;
  bool notificationSocketConnecting = false;
  int notificationReconnectSeconds = 1;
  int lastAdminEventId = 0;
  int appBadgeCount = 0;
  final knownOrderIds = <String>{};
  final knownRechargeIds = <String>{};
  final knownWithdrawalIds = <String>{};
  final seenAdminEventIds = <int>{};
  final pendingAlerts = <_BusinessAlert>[];

  @override
  void initState() {
    super.initState();
    aiConversationId = 'app-${DateTime.now().microsecondsSinceEpoch}';
    WidgetsBinding.instance.addObserver(this);
    input.addListener(() => setState(() => hasText = input.text.trim().isNotEmpty));
    _loadAiSessionPolicy();
    _loadSummary();
    setAdminNotificationHandler(_handleNativeNotification);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAdminNotifications();
      _pollBusinessAlerts();
    });
    notificationTimer = Timer.periodic(const Duration(seconds: 15), (_) => _pollBusinessAlerts());
  }

  Future<void> _loadSummary() async {
    try {
      final result = await Future.wait([
        widget.session.api.list('/api/orders/admin/all'),
        widget.session.api.list('/api/points/recharge/admin/all?status=pending'),
        widget.session.api.list('/api/riders/admin/withdrawals'),
      ]);
      final orders = result[0];
      final recharges = result[1];
      final withdrawals = result[2];
      _applySummary(orders, recharges, withdrawals);
    } catch (_) {
      if (mounted) setState(() => summaryLoading = false);
    }
  }

  Future<void> _loadAiSessionPolicy() async {
    try {
      final data = await widget.session.api.request('GET', '/api/admin/ai/capabilities');
      if (data is! Map) return;
      final seconds = int.tryParse('${data['conversation_idle_seconds'] ?? ''}');
      if (seconds == null || !mounted) return;
      aiIdleSeconds = seconds.clamp(300, 604800) as int;
      _scheduleAiSessionExpiry();
    } catch (_) {
      // 兼容尚未升级的后端，继续使用默认 1800 秒。
    }
  }

  String get _aiIdleLabel => aiIdleSeconds % 60 == 0
      ? '${aiIdleSeconds ~/ 60}分钟'
      : '$aiIdleSeconds秒';

  String get _aiClearPath =>
      '/api/admin/ai/clear?conversation_id=${Uri.encodeQueryComponent(aiConversationId)}';

  bool get _aiSessionExpired {
    final last = aiLastActivityAt;
    return last != null && DateTime.now().difference(last).inSeconds >= aiIdleSeconds;
  }

  void _markAiSessionActive() {
    aiLastActivityAt = DateTime.now();
    _scheduleAiSessionExpiry();
  }

  void _scheduleAiSessionExpiry() {
    aiSessionTimer?.cancel();
    final last = aiLastActivityAt;
    if (last == null) return;
    final elapsed = DateTime.now().difference(last);
    final remaining = Duration(seconds: aiIdleSeconds) - elapsed;
    aiSessionTimer = Timer(
      remaining.isNegative ? Duration.zero : remaining,
      _expireAiSessionIfNeeded,
    );
  }

  Future<void> _expireAiSessionIfNeeded() async {
    if (!_aiSessionExpired || aiSessionExpiring) return;
    aiSessionExpiring = true;
    aiSessionTimer?.cancel();
    aiLastActivityAt = null;
    try {
      await widget.session.api.request('POST', _aiClearPath);
    } catch (_) {
      // 后端也会按同一闲置时间拒绝继承过期上下文。
    }
    if (mounted) {
      setState(() {
        messages
          ..clear()
          ..add(_AiMessage(
            role: _AiRole.assistant,
            text: '上次会话已闲置超过$_aiIdleLabel，本地记录已清空。现在是一个新话题。',
          ));
      });
    }
    aiSessionExpiring = false;
  }

  void _applySummary(List<dynamic> orders, List<dynamic> recharges, List<dynamic> withdrawals) {
    if (!mounted) return;
    final now = DateTime.now();
    final today = orders.where((order) {
      final created = DateTime.tryParse('${order['created_at']}')?.toLocal();
      return created != null && created.year == now.year && created.month == now.month && created.day == now.day;
    }).toList();
    setState(() {
      todayOrders = today.length;
      pendingOrders = orders.where((order) => order['status'] == 'pending').length;
      processingOrders = orders.where((order) => order['status'] == 'processing').length;
      pendingRecharges = recharges.where((item) => '${item['status'] ?? 'pending'}' == 'pending').length;
      pendingWithdrawals = withdrawals.where((item) => '${item['status'] ?? 'pending'}' == 'pending').length;
      todayRevenue = today.where((order) => {'processing', 'shipping', 'completed'}.contains(order['status'])).fold<double>(0, (sum, order) => sum + number(order['total']));
      summaryLoading = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    setAdminNotificationHandler(null);
    notificationTimer?.cancel();
    aiSessionTimer?.cancel();
    alertSoundTimer?.cancel();
    notificationReconnectTimer?.cancel();
    notificationPingTimer?.cancel();
    notificationSocketSubscription?.cancel();
    notificationSocket?.sink.close();
    stopAdminAlertSound();
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _expireAiSessionIfNeeded();
      notificationReconnectTimer?.cancel();
      _resetNotificationSocket();
      if (alertsEnabled) {
        _registerApnsDevice().catchError((_) {});
      }
      _catchUpAdminEvents().then((_) => _connectNotificationSocket());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      notificationReconnectTimer?.cancel();
      _resetNotificationSocket();
    }
  }

  void _resetNotificationSocket() {
    notificationPingTimer?.cancel();
    notificationSocketSubscription?.cancel();
    notificationSocketSubscription = null;
    notificationSocket?.sink.close();
    notificationSocket = null;
  }

  Future<void> _initializeAdminNotifications() async {
    lastAdminEventId =
        widget.session.prefs.getInt('admin_last_event_id') ?? 0;
    final enabled = await restoreAdminAlerts();
    if (!mounted) return;
    setState(() => alertsEnabled = enabled);
    if (enabled) {
      try {
        await _registerApnsDevice();
      } catch (_) {}
    }
    final initialNotification = await getInitialAdminNotification();
    if (initialNotification != null && mounted) {
      await _handleNativeNotification(
        'notificationOpened',
        initialNotification,
      );
    }
    await _catchUpAdminEvents();
    if (!mounted) return;
    _connectNotificationSocket();
  }

  Future<void> _handleNativeNotification(
    String method,
    Map<String, dynamic> payload,
  ) async {
    if (!mounted || !widget.session.signedIn) return;
    await _applyBadgeCount(_badgeFromPayload(payload));
    switch (method) {
      case 'apnsToken':
        await _registerApnsDevice(
          token: payload['device_token']?.toString(),
          environment: payload['environment']?.toString(),
        );
        return;
      case 'notificationReceived':
        await _handleAdminEvent(payload);
        return;
      case 'notificationOpened':
        await _handleAdminEvent(payload, openDirectly: true);
        return;
      case 'apnsError':
        if (mounted) {
          showMessage(
            context,
            payload['message']?.toString() ?? 'iOS 推送注册失败',
            error: true,
          );
        }
        return;
    }
  }

  Future<void> _registerApnsDevice({
    String? token,
    String? environment,
  }) async {
    final deviceToken = token ?? await getAdminApnsToken();
    if (deviceToken == null || deviceToken.trim().isEmpty) return;
    final apnsEnvironment = environment ?? await getAdminApnsEnvironment();
    await widget.session.api.request(
      'POST',
      '/api/admin/notifications/devices',
      body: {
        'device_token': deviceToken.trim(),
        'environment': apnsEnvironment,
        'device_name': 'SEAOVA iOS 管理端',
      },
    );
  }

  Future<void> _catchUpAdminEvents() async {
    try {
      final data = await widget.session.api.request(
        'GET',
        '/api/admin/notifications/events?after_id=0&pending_only=true&limit=500',
      );
      if (data is! Map) return;
      await _applyBadgeCount(data['pending_count']);
      final items = data['items'];
      if (items is! List) return;
      for (final item in items.whereType<Map>()) {
        await _handleAdminEvent(Map<String, dynamic>.from(item));
      }
    } catch (_) {
      // WebSocket 与原有轮询仍会继续工作，下次重连时再次补拉。
    }
  }

  Future<void> _connectNotificationSocket() async {
    if (!mounted ||
        !widget.session.signedIn ||
        notificationSocketConnecting ||
        notificationSocket != null) {
      return;
    }
    notificationSocketConnecting = true;
    try {
      await _catchUpAdminEvents();
      final data = await widget.session.api.request(
        'POST',
        '/api/admin/notifications/ws-ticket',
      );
      final ticket = data is Map ? data['ticket']?.toString() : null;
      if (ticket == null || ticket.isEmpty) {
        throw const ApiException('实时通知连接凭证为空');
      }
      final apiUri = Uri.parse(widget.session.apiBase);
      final socketUri = apiUri.replace(
        scheme: apiUri.scheme == 'https' ? 'wss' : 'ws',
        path: '/api/admin/notifications/ws',
        queryParameters: {'ticket': ticket},
      );
      final socket = WebSocketChannel.connect(socketUri);
      await socket.ready;
      if (!mounted) {
        await socket.sink.close();
        return;
      }
      notificationSocket = socket;
      notificationReconnectSeconds = 1;
      notificationSocketSubscription = socket.stream.listen(
        _handleSocketMessage,
        onError: (_) => _scheduleNotificationReconnect(),
        onDone: _scheduleNotificationReconnect,
        cancelOnError: true,
      );
      notificationPingTimer?.cancel();
      notificationPingTimer = Timer.periodic(
        const Duration(seconds: 25),
        (_) => notificationSocket?.sink.add('ping'),
      );
    } catch (_) {
      _scheduleNotificationReconnect();
    } finally {
      notificationSocketConnecting = false;
    }
  }

  void _handleSocketMessage(dynamic raw) {
    try {
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! Map || decoded['type'] != 'admin_event') return;
      _applyBadgeCount(decoded['pending_count']);
      final event = decoded['event'];
      if (event is Map) {
        _handleAdminEvent(Map<String, dynamic>.from(event));
      }
    } catch (_) {}
  }

  void _scheduleNotificationReconnect() {
    _resetNotificationSocket();
    if (!mounted || !widget.session.signedIn) return;
    notificationReconnectTimer?.cancel();
    notificationReconnectTimer = Timer(
      Duration(seconds: notificationReconnectSeconds),
      _connectNotificationSocket,
    );
    notificationReconnectSeconds =
        (notificationReconnectSeconds * 2).clamp(1, 30) as int;
  }

  int? _eventId(Map<String, dynamic> event) {
    final raw = event['id'] ?? event['event_id'];
    return raw is int ? raw : int.tryParse('$raw');
  }

  Map<String, dynamic> _eventPayload(Map<String, dynamic> event) {
    final raw = event['payload'];
    return raw is Map ? Map<String, dynamic>.from(raw) : event;
  }

  dynamic _badgeFromPayload(Map<String, dynamic> payload) {
    final direct = payload['badge'];
    if (direct != null) return direct;
    final aps = payload['aps'];
    return aps is Map ? aps['badge'] : null;
  }

  Future<void> _applyBadgeCount(dynamic raw) async {
    final parsed = raw is int ? raw : int.tryParse('${raw ?? ''}');
    if (parsed == null) return;
    appBadgeCount = parsed.clamp(0, 999) as int;
    await setAdminAppBadge(appBadgeCount);
  }

  Future<void> _refreshAdminBadgeCount() async {
    try {
      final data = await widget.session.api.request(
        'GET',
        '/api/admin/notifications/events?after_id=0&pending_only=true&limit=1',
      );
      if (data is Map) await _applyBadgeCount(data['pending_count']);
    } catch (_) {}
  }

  String _eventText(
    Map<String, dynamic> event,
    String key,
    String fallback,
  ) {
    final direct = event[key]?.toString();
    if (direct != null && direct.isNotEmpty) return direct;
    final aps = event['aps'];
    if (aps is Map) {
      final alert = aps['alert'];
      if (alert is Map) {
        final value = alert[key]?.toString();
        if (value != null && value.isNotEmpty) return value;
      }
    }
    return fallback;
  }

  Future<void> _rememberEvent(int? eventId) async {
    if (eventId == null) return;
    seenAdminEventIds.add(eventId);
    if (eventId <= lastAdminEventId) return;
    lastAdminEventId = eventId;
    await widget.session.prefs.setInt('admin_last_event_id', eventId);
  }

  Future<void> _handleAdminEvent(
    Map<String, dynamic> event, {
    bool openDirectly = false,
  }) async {
    final eventType = event['event_type']?.toString();
    final type = switch (eventType) {
      'new_order' => _BusinessAlertType.order,
      'new_recharge' => _BusinessAlertType.recharge,
      'new_rider_withdrawal' => _BusinessAlertType.withdrawal,
      _ => null,
    };
    if (type == null) return;

    final eventId = _eventId(event);
    final wasSeen = eventId != null && seenAdminEventIds.contains(eventId);
    await _rememberEvent(eventId);
    final payload = _eventPayload(event);
    final fallbackTitle = switch (type) {
      _BusinessAlertType.order => '收到新订单',
      _BusinessAlertType.recharge => '收到新充值',
      _BusinessAlertType.withdrawal => '收到骑手提现',
    };
    final fallbackBody = switch (type) {
      _BusinessAlertType.order => '有一笔新订单等待处理',
      _BusinessAlertType.recharge => '有一笔新充值等待审核',
      _BusinessAlertType.withdrawal => '有一笔骑手提现等待审核',
    };
    final alert = _BusinessAlert(
      type: type,
      title: _eventText(event, 'title', fallbackTitle),
      body: _eventText(event, 'body', fallbackBody),
      eventId: eventId,
      recordId: (payload['order_id'] ?? payload['recharge_id'] ?? payload['withdrawal_id'])?.toString(),
    );
    if (alert.recordId != null) {
      if (type == _BusinessAlertType.order) {
        knownOrderIds.add(alert.recordId!);
      } else if (type == _BusinessAlertType.recharge) {
        knownRechargeIds.add(alert.recordId!);
      } else {
        knownWithdrawalIds.add(alert.recordId!);
      }
    }

    if (openDirectly) {
      await _acknowledgeAdminEvent(eventId);
      await _openAlertTarget(alert);
      return;
    }
    if (wasSeen) return;
    pendingAlerts.add(alert);
    if (!alertDialogOpen) _showNextBusinessAlert();
  }

  Future<void> _acknowledgeAdminEvent(int? eventId) async {
    if (eventId == null) return;
    try {
      final data = await widget.session.api.request(
        'POST',
        '/api/admin/notifications/events/$eventId/ack',
      );
      if (data is Map) await _applyBadgeCount(data['pending_count']);
    } catch (_) {}
  }

  Future<void> _openAlertTarget(_BusinessAlert alert) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => switch (alert.type) {
          _BusinessAlertType.order => OrdersPage(session: widget.session),
          _BusinessAlertType.recharge => RechargePage(session: widget.session),
          _BusinessAlertType.withdrawal => RiderWithdrawalsPage(session: widget.session),
        },
      ),
    );
    if (mounted) _loadSummary();
  }

  String _recordId(Map<String, dynamic> item) =>
      '${item['id'] ?? item['order_no'] ?? item['created_at'] ?? item.hashCode}';

  Future<void> _pollBusinessAlerts() async {
    if (notificationPolling || !widget.session.signedIn) return;
    notificationPolling = true;
    try {
      final result = await Future.wait([
        widget.session.api.list('/api/orders/admin/all'),
        widget.session.api.list('/api/points/recharge/admin/all'),
        widget.session.api.list('/api/riders/admin/withdrawals'),
      ]);
      if (!mounted) return;
      final orders = result[0];
      final recharges = result[1];
      final withdrawals = result[2];
      _applySummary(orders, recharges, withdrawals);

      if (!notificationSeeded) {
        knownOrderIds.addAll(orders.map(_recordId));
        knownRechargeIds.addAll(recharges.map(_recordId));
        knownWithdrawalIds.addAll(withdrawals.map(_recordId));
        notificationSeeded = true;
        return;
      }

      final newOrders = orders
          .where((item) => !knownOrderIds.contains(_recordId(item)))
          .toList()
        ..sort((a, b) => '${a['created_at']}'.compareTo('${b['created_at']}'));
      final newRecharges = recharges
          .where((item) =>
              !knownRechargeIds.contains(_recordId(item)) &&
              '${item['status'] ?? 'pending'}' == 'pending')
          .toList()
        ..sort((a, b) => '${a['created_at']}'.compareTo('${b['created_at']}'));
      final newWithdrawals = withdrawals
          .where((item) =>
              !knownWithdrawalIds.contains(_recordId(item)) &&
              '${item['status'] ?? 'pending'}' == 'pending')
          .toList()
        ..sort((a, b) => '${a['created_at']}'.compareTo('${b['created_at']}'));

      knownOrderIds.addAll(orders.map(_recordId));
      knownRechargeIds.addAll(recharges.map(_recordId));
      knownWithdrawalIds.addAll(withdrawals.map(_recordId));

      for (final order in newOrders) {
        final alert = _BusinessAlert(
          type: _BusinessAlertType.order,
          title: '收到新订单',
          body: '订单 ${order['order_no'] ?? '#${order['id']}'} · ${money(order['total'])}',
        );
        pendingAlerts.add(alert);
        showAdminSystemNotification(title: alert.title, body: alert.body);
      }
      for (final recharge in newRecharges) {
        final alert = _BusinessAlert(
          type: _BusinessAlertType.recharge,
          title: '收到新充值',
          body: '充值单 #${recharge['id']} · ${money(recharge['amount'])} · 等待审核',
        );
        pendingAlerts.add(alert);
        showAdminSystemNotification(title: alert.title, body: alert.body);
      }
      for (final withdrawal in newWithdrawals) {
        final alert = _BusinessAlert(
          type: _BusinessAlertType.withdrawal,
          title: '收到骑手提现',
          body: '提现单 #${withdrawal['id']} · ${money(withdrawal['amount'])} · 等待审核',
        );
        pendingAlerts.add(alert);
        showAdminSystemNotification(title: alert.title, body: alert.body);
      }

      if (newOrders.isNotEmpty || newRecharges.isNotEmpty || newWithdrawals.isNotEmpty) {
        await _refreshAdminBadgeCount();
      }

      if (pendingAlerts.isNotEmpty && !alertDialogOpen) _showNextBusinessAlert();
    } catch (_) {
      // 后台提醒失败不打断当前操作，下一轮会自动重试。
    } finally {
      notificationPolling = false;
    }
  }

  Future<void> _enableAlerts() async {
    final enabled = await enableAdminAlerts();
    if (!mounted) return;
    setState(() => alertsEnabled = enabled);
    if (enabled) {
      try {
        await _registerApnsDevice();
      } catch (e) {
        if (mounted) showMessage(context, '通知已授权，但设备注册失败：$e', error: true);
        return;
      }
    }
    showMessage(
      context,
      enabled ? 'iOS 后台通知和提示音已开启' : '未授权通知，请在 iPhone 系统设置中允许通知',
      error: !enabled,
    );
  }

  Future<void> _showNextBusinessAlert() async {
    if (!mounted || alertDialogOpen || pendingAlerts.isEmpty) return;
    alertDialogOpen = true;
    final alert = pendingAlerts.removeAt(0);
    await playAdminAlertSound();
    alertSoundTimer?.cancel();
    alertSoundTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => playAdminAlertSound(),
    );

    final open = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: const Color(0xffffeeee),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            switch (alert.type) {
              _BusinessAlertType.order => Icons.receipt_long_rounded,
              _BusinessAlertType.recharge => Icons.account_balance_wallet_rounded,
              _BusinessAlertType.withdrawal => Icons.delivery_dining_rounded,
            },
            color: AdminPalette.error,
          ),
        ),
        title: Text(alert.title, textAlign: TextAlign.center),
        content: Text(alert.body, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('稍后处理'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(switch (alert.type) {
              _BusinessAlertType.order => '查看订单',
              _BusinessAlertType.recharge => '审核充值',
              _BusinessAlertType.withdrawal => '审核提现',
            }),
          ),
        ],
      ),
    );
    alertSoundTimer?.cancel();
    await stopAdminAlertSound();
    alertDialogOpen = false;

    if (open == true && mounted) {
      await _acknowledgeAdminEvent(alert.eventId);
      await _openAlertTarget(alert);
    }
    if (mounted && pendingAlerts.isNotEmpty) _showNextBusinessAlert();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? input.text).trim();
    if (text.isEmpty || sending) return;
    if (aiSessionExpiring) {
      showMessage(context, '正在同步新会话，请稍后再发送');
      return;
    }
    await _expireAiSessionIfNeeded();
    if (!mounted) return;
    if (preset == null) input.clear();
    _markAiSessionActive();
    setState(() {
      messages.add(_AiMessage(role: _AiRole.user, text: text));
      sending = true;
    });
    _scrollToEnd();
    try {
      final data = await widget.session.api.request('POST', '/api/admin/ai/chat', body: {
        'message': text,
        'conversation_id': aiConversationId,
      });
      final reply = data is Map ? '${data['reply'] ?? ''}'.trim() : '';
      final display = data is Map ? _AiDisplay.tryParse(data['display']) : null;
      if (!mounted) return;
      final serverStartedNewSession = reply.startsWith('【新会话】') ||
          (display?.text.startsWith('【新会话】') ?? false);
      setState(() {
        if (serverStartedNewSession && messages.isNotEmpty) {
          final currentQuestion = messages.last;
          messages
            ..clear()
            ..add(currentQuestion);
        }
        messages.add(_AiMessage(
          role: _AiRole.assistant,
          text: reply.isEmpty ? '没有查到相关信息。' : reply,
          display: display,
        ));
      });
      _markAiSessionActive();
    } catch (e) {
      if (!mounted) return;
      setState(() => messages.add(_AiMessage(role: _AiRole.assistant, text: '请求异常：$e', error: true)));
    } finally {
      if (mounted) {
        setState(() => sending = false);
        _scrollToEnd();
      }
    }
  }

  Future<void> _clear() async {
    if (sending || aiSessionExpiring) return;
    setState(() => sending = true);
    try {
      await widget.session.api.request('POST', _aiClearPath);
      aiSessionTimer?.cancel();
      aiLastActivityAt = null;
      if (!mounted) return;
      setState(() {
        messages
          ..clear()
          ..add(const _AiMessage(role: _AiRole.assistant, text: '已开始新话题。\n有什么问题都可以问我哦。'));
      });
    } catch (e) {
      if (mounted) showMessage(context, '服务器未能清空会话，请重试：$e', error: true);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      scroll.animateTo(scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
    });
  }

  void _openPortal(_PortalLink portal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PortalPage(portal: portal),
      ),
    );
  }

  Future<void> _openPendingCenter() async {
    final orderCount = pendingOrders + processingOrders;
    final entries = <_PendingEntry>[
      if (orderCount > 0)
        _PendingEntry('订单消息', orderCount, Icons.receipt_long_outlined, 'orders'),
      if (pendingRecharges > 0)
        _PendingEntry('充值审核', pendingRecharges, Icons.account_balance_wallet_outlined, 'recharges'),
      if (pendingWithdrawals > 0)
        _PendingEntry('骑手提现', pendingWithdrawals, Icons.delivery_dining_outlined, 'withdrawals'),
    ];
    final target = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(20, 18, 12, 8),
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        title: Row(children: [
          const Expanded(child: Text('待处理订单', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          IconButton(
            tooltip: '关闭',
            onPressed: () => Navigator.pop(dialogContext),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ]),
        content: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 380),
          child: entries.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 22),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.task_alt_rounded, color: AdminPalette.primary, size: 34),
                    SizedBox(height: 10),
                    Text('目前没有待处理事项', style: TextStyle(color: AdminPalette.muted)),
                  ]),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Material(
                      color: AdminPalette.canvas,
                      borderRadius: BorderRadius.circular(10),
                      child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        leading: Icon(entry.icon, color: AdminPalette.ink),
                        title: Text(entry.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: AdminPalette.error, borderRadius: BorderRadius.circular(999)),
                            child: Text('${entry.count}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded, color: AdminPalette.subtle),
                        ]),
                        onTap: () => Navigator.pop(dialogContext, entry.target),
                      ),
                    ),
                  )).toList(),
                ),
        ),
      ),
    );
    if (!mounted || target == null) return;
    final page = switch (target) {
      'recharges' => RechargePage(session: widget.session),
      'withdrawals' => RiderWithdrawalsPage(session: widget.session),
      _ => OrdersPage(session: widget.session),
    };
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) _loadSummary();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: shellKey,
      drawer: _AdminDrawer(session: widget.session),
      backgroundColor: AdminPalette.surface,
      appBar: AppBar(
        leading: IconButton(onPressed: () => shellKey.currentState?.openDrawer(), icon: const Icon(Icons.menu_rounded)),
        backgroundColor: AdminPalette.surface,
        title: const Text('SEAOVA', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 960;
          return Row(children: [
            Expanded(child: _buildChat(desktop)),
            if (desktop) _PortalRail(onOpen: _openPortal),
          ]);
        },
      ),
    );
  }

  Widget _buildChat(bool desktop) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Column(children: [
    _ConsoleSummary(
      loading: summaryLoading,
      orders: todayOrders,
      revenue: todayRevenue,
      actionNeeded: pendingOrders + processingOrders + pendingRecharges + pendingWithdrawals,
      onPendingTap: _openPendingCenter,
    ),
    _ChatToolbar(
      sending: sending,
      alertsEnabled: alertsEnabled,
      onEnableAlerts: _enableAlerts,
      onNewTopic: _clear,
    ),
    Expanded(
      child: ListView.builder(
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
        itemCount: messages.length + (sending ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == messages.length) return const _AiThinking();
          return _AiBubble(
            message: messages[index],
            onAction: sending ? null : (value) => _send(value),
          );
        },
      ),
    ),
    if (!desktop && !keyboardVisible) _PortalStrip(onOpen: _openPortal),
    SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.only(left: 20, right: 6, top: 4, bottom: 4),
          decoration: BoxDecoration(
            color: AdminPalette.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminPalette.line),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6, top: 6),
                child: TextField(
                  controller: input,
                  minLines: 1,
                  maxLines: 6,
                  textInputAction: TextInputAction.newline,
                  scrollPadding: mobileFormScrollPadding(context),
                  style: const TextStyle(fontSize: 15, height: 1.4),
                  decoration: const InputDecoration(
                    hintText: '问订单、营收、商品或用户…',
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(color: hasText ? AdminPalette.ink : AdminPalette.subtle.withOpacity(.3), borderRadius: BorderRadius.circular(8)),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  onPressed: (sending || !hasText) ? null : _send,
                  icon: sending
                      ? const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.arrow_upward_rounded, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
      ),
    ),
    ]);
  }
}

class _ChatToolbar extends StatelessWidget {
  const _ChatToolbar({required this.sending, required this.alertsEnabled, required this.onEnableAlerts, required this.onNewTopic});
  final bool sending;
  final bool alertsEnabled;
  final VoidCallback onEnableAlerts;
  final VoidCallback onNewTopic;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 390;
      return Container(
        height: 44,
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 20),
        decoration: const BoxDecoration(
          color: AdminPalette.surface,
          border: Border(bottom: BorderSide(color: AdminPalette.line)),
        ),
        child: Row(children: [
          if (!compact) const Text('有什么问题都可以问我', style: TextStyle(fontSize: 11.5, color: AdminPalette.muted)),
          if (!compact) const Spacer(),
          TextButton.icon(
            onPressed: alertsEnabled ? null : onEnableAlerts,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(alertsEnabled ? Icons.notifications_active_outlined : Icons.notifications_none_rounded, size: 15),
            label: Text(alertsEnabled ? '提醒已开启' : '开启提醒', style: const TextStyle(fontSize: 11.5)),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: sending ? null : onNewTopic,
            style: TextButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7), side: const BorderSide(color: AdminPalette.line)),
            ),
            icon: const Icon(Icons.add_rounded, size: 15),
            label: const Text('新话题', style: TextStyle(fontSize: 11.5)),
          ),
        ]),
      );
    },
  );
}

class _ConsoleSummary extends StatelessWidget {
  const _ConsoleSummary({required this.loading, required this.orders, required this.revenue, required this.actionNeeded, required this.onPendingTap});
  final bool loading;
  final int orders;
  final double revenue;
  final int actionNeeded;
  final VoidCallback onPendingTap;

  @override
  Widget build(BuildContext context) {
    final placeholder = loading ? '—' : null;
    final pendingButton = Material(
      color: actionNeeded > 0 ? const Color(0xffc62828) : AdminPalette.lineSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: actionNeeded > 0 ? const Color(0xffc62828) : AdminPalette.line),
      ),
      child: InkWell(
        onTap: onPendingTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(actionNeeded > 0 ? Icons.priority_high_rounded : Icons.task_alt_rounded, size: 15, color: actionNeeded > 0 ? Colors.white : AdminPalette.muted),
            const SizedBox(width: 6),
            Text('待处理订单', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: actionNeeded > 0 ? Colors.white : AdminPalette.ink)),
            const SizedBox(width: 6),
            Text(placeholder ?? '$actionNeeded', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: actionNeeded > 0 ? Colors.white : AdminPalette.ink)),
            const SizedBox(width: 3),
            Icon(Icons.chevron_right_rounded, size: 16, color: actionNeeded > 0 ? Colors.white70 : AdminPalette.subtle),
          ]),
        ),
      ),
    );

    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 390;
      return Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18, vertical: 10),
        decoration: const BoxDecoration(color: AdminPalette.surface, border: Border(bottom: BorderSide(color: AdminPalette.line))),
        child: compact
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: _TinyMetric(label: '今日订单', value: placeholder ?? '$orders')),
                  const SizedBox(width: 16),
                  Expanded(child: _TinyMetric(label: '今日收款', value: placeholder ?? money(revenue))),
                ]),
                const SizedBox(height: 8),
                pendingButton,
              ])
            : Row(children: [
                _TinyMetric(label: '今日订单', value: placeholder ?? '$orders'),
                const SizedBox(width: 18),
                Container(width: 1, height: 28, color: AdminPalette.line),
                const SizedBox(width: 18),
                _TinyMetric(label: '今日收款', value: placeholder ?? money(revenue)),
                const Spacer(),
                pendingButton,
              ]),
      );
    });
  }
}

class _TinyMetric extends StatelessWidget {
  const _TinyMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
    Text(label, style: const TextStyle(fontSize: 9.5, color: AdminPalette.muted)),
    const SizedBox(height: 2),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AdminPalette.ink)),
  ]);
}

enum _BusinessAlertType { order, recharge, withdrawal }

class _BusinessAlert {
  const _BusinessAlert({
    required this.type,
    required this.title,
    required this.body,
    this.eventId,
    this.recordId,
  });
  final _BusinessAlertType type;
  final String title;
  final String body;
  final int? eventId;
  final String? recordId;
}

class _PendingEntry {
  const _PendingEntry(this.label, this.count, this.icon, this.target);
  final String label;
  final int count;
  final IconData icon;
  final String target;
}

class _PortalLink {
  const _PortalLink(this.label, this.url, this.icon);
  final String label;
  final String url;
  final IconData icon;
}

class _PortalPage extends StatefulWidget {
  const _PortalPage({required this.portal});
  final _PortalLink portal;

  @override
  State<_PortalPage> createState() => _PortalPageState();
}

class _PortalPageState extends State<_PortalPage> {
  late final WebViewController controller;

  @override
  void initState() {
    super.initState();
    controller = WebViewController();
    controller.loadRequest(Uri.parse(widget.portal.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(
      leading: IconButton(onPressed: () => Navigator.pop(context), tooltip: '关闭', icon: const Icon(Icons.close_rounded)),
      title: Text(widget.portal.label),
      bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Container(height: 1, color: AdminPalette.line)),
    ),
    body: WebViewWidget(controller: controller),
  );
}

class _PortalRail extends StatelessWidget {
  const _PortalRail({required this.onOpen});
  final ValueChanged<_PortalLink> onOpen;

  @override
  Widget build(BuildContext context) => Container(
    width: 168,
    padding: const EdgeInsets.fromLTRB(14, 22, 14, 18),
    decoration: const BoxDecoration(color: AdminPalette.canvas, border: Border(left: BorderSide(color: AdminPalette.line))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Text('业务端', style: TextStyle(fontSize: 12, color: AdminPalette.muted, fontWeight: FontWeight.w600))),
      const SizedBox(height: 12),
      ..._portalLinks.map((portal) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _PortalButton(portal: portal, onTap: () => onOpen(portal)),
      )),
    ]),
  );
}

class _PortalStrip extends StatelessWidget {
  const _PortalStrip({required this.onOpen});
  final ValueChanged<_PortalLink> onOpen;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      scrollDirection: Axis.horizontal,
      itemCount: _portalLinks.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (_, index) {
        final portal = _portalLinks[index];
        return _PortalButton(portal: portal, onTap: () => onOpen(portal), compact: true);
      },
    ),
  );
}

class _PortalButton extends StatelessWidget {
  const _PortalButton({required this.portal, required this.onTap, this.compact = false});
  final _PortalLink portal;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9), side: const BorderSide(color: AdminPalette.line)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 13 : 12, vertical: compact ? 9 : 13),
        child: Row(children: [
          Icon(portal.icon, size: 17, color: AdminPalette.ink),
          const SizedBox(width: 8),
          if (compact)
            Text(portal.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))
          else
            Expanded(child: Text(portal.label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600))),
          if (!compact) const Icon(Icons.open_in_full_rounded, size: 13, color: AdminPalette.subtle),
        ]),
      ),
    ),
  );
}

// ---------------------------------------------------------
// iOS 风 扁平气泡组件
// ---------------------------------------------------------

enum _AiRole { user, assistant }

class _AiMessage {
  const _AiMessage({required this.role, required this.text, this.error = false, this.display});
  final _AiRole role;
  final String text;
  final bool error;
  final _AiDisplay? display;
}

class _AiDisplay {
  const _AiDisplay({
    required this.type,
    required this.title,
    required this.text,
    required this.items,
    required this.table,
    required this.actions,
  });

  final String type;
  final String title;
  final String text;
  final List<_AiDisplayItem> items;
  final _AiDisplayTable? table;
  final List<_AiDisplayAction> actions;

  static _AiDisplay? tryParse(dynamic raw) {
    if (raw is! Map || int.tryParse('${raw['schema_version']}') != 1) return null;
    const allowedTypes = {'answer', 'clarify', 'plan', 'result', 'unsupported'};
    final requestedType = '${raw['type'] ?? 'answer'}';
    final items = <_AiDisplayItem>[];
    if (raw['items'] is List) {
      for (final item in (raw['items'] as List).take(20)) {
        if (item is! Map) continue;
        final label = '${item['label'] ?? ''}'.trim();
        if (label.isEmpty) continue;
        items.add(_AiDisplayItem(label, item['value']));
      }
    }
    final actions = <_AiDisplayAction>[];
    if (raw['actions'] is List) {
      for (final action in (raw['actions'] as List).take(2)) {
        if (action is! Map) continue;
        final id = '${action['id'] ?? ''}'.trim();
        final label = '${action['label'] ?? ''}'.trim();
        final value = '${action['value'] ?? ''}'.trim();
        if (!{'confirm', 'cancel'}.contains(id) || label.isEmpty || value.isEmpty) continue;
        actions.add(_AiDisplayAction(id, label, value, '${action['style'] ?? 'secondary'}'));
      }
    }
    return _AiDisplay(
      type: allowedTypes.contains(requestedType) ? requestedType : 'answer',
      title: '${raw['title'] ?? ''}'.trim(),
      text: '${raw['text'] ?? ''}'.trim(),
      items: items,
      table: _AiDisplayTable.tryParse(raw['table']),
      actions: actions,
    );
  }
}

class _AiDisplayItem {
  const _AiDisplayItem(this.label, this.value);
  final String label;
  final dynamic value;
}

class _AiDisplayTable {
  const _AiDisplayTable(this.columns, this.rows, this.truncated);
  final List<String> columns;
  final List<List<dynamic>> rows;
  final bool truncated;

  static _AiDisplayTable? tryParse(dynamic raw) {
    if (raw is! Map || raw['columns'] is! List) return null;
    final columns = (raw['columns'] as List)
        .take(8)
        .map((value) => '$value'.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    if (columns.isEmpty) return null;
    final rows = <List<dynamic>>[];
    if (raw['rows'] is List) {
      for (final row in (raw['rows'] as List).take(20)) {
        if (row is! List) continue;
        final values = row.take(columns.length).toList();
        while (values.length < columns.length) {
          values.add(null);
        }
        rows.add(values);
      }
    }
    return _AiDisplayTable(columns, rows, raw['truncated'] == true);
  }
}

class _AiDisplayAction {
  const _AiDisplayAction(this.id, this.label, this.value, this.style);
  final String id;
  final String label;
  final String value;
  final String style;
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({required this.message, this.onAction});
  final _AiMessage message;
  final ValueChanged<String>? onAction;

  @override
  Widget build(BuildContext context) {
    final mine = message.role == _AiRole.user;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .82),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: mine ? AdminPalette.lineSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(20).copyWith(
            bottomLeft: Radius.circular(mine ? 20 : 4),
            bottomRight: Radius.circular(mine ? 4 : 20),
          ),
        ),
        child: mine || message.display == null || message.error
            ? Text(
                message.text,
                style: TextStyle(
                  color: message.error ? AdminPalette.error : AdminPalette.ink,
                  height: 1.5,
                  fontSize: 15,
                ),
              )
            : _AiDisplayView(display: message.display!, fallbackText: message.text, onAction: onAction),
      ),
    );
  }
}

class _AiDisplayView extends StatelessWidget {
  const _AiDisplayView({required this.display, required this.fallbackText, this.onAction});
  final _AiDisplay display;
  final String fallbackText;
  final ValueChanged<String>? onAction;

  @override
  Widget build(BuildContext context) {
    final body = display.text.isEmpty ? fallbackText : display.text;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (display.title.isNotEmpty) ...[
        Text(display.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AdminPalette.ink)),
        const SizedBox(height: 6),
      ],
      if (body.isNotEmpty)
        Text(body, style: TextStyle(color: display.type == 'unsupported' ? AdminPalette.error : AdminPalette.ink, height: 1.5, fontSize: 15)),
      if (display.items.isNotEmpty) ...[
        const SizedBox(height: 12),
        ...display.items.map((item) => Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 92, child: Text(item.label, style: const TextStyle(color: AdminPalette.muted, fontSize: 12.5))),
            const SizedBox(width: 8),
            Expanded(child: Text(item.value == null ? '—' : '${item.value}', style: const TextStyle(color: AdminPalette.ink, fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
        )),
      ],
      if (display.table != null) ...[
        const SizedBox(height: 12),
        _AiDataTable(table: display.table!),
      ],
      if (display.actions.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: display.actions.map(_buildAction).toList()),
      ],
    ]);
  }

  Widget _buildAction(_AiDisplayAction action) {
    final callback = onAction == null ? null : () => onAction!(action.value);
    if (action.style == 'secondary' || action.id == 'cancel') {
      return OutlinedButton(onPressed: callback, child: Text(action.label));
    }
    return FilledButton(
      style: action.style == 'danger'
          ? FilledButton.styleFrom(backgroundColor: AdminPalette.error)
          : null,
      onPressed: callback,
      child: Text(action.label),
    );
  }
}

class _AiDataTable extends StatelessWidget {
  const _AiDataTable({required this.table});
  final _AiDisplayTable table;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border.all(color: AdminPalette.line), borderRadius: BorderRadius.circular(8)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: const TableBorder(horizontalInside: BorderSide(color: AdminPalette.line), verticalInside: BorderSide(color: AdminPalette.line)),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AdminPalette.canvas),
                children: table.columns.map((value) => _AiTableCell(value: value, header: true)).toList(),
              ),
              ...table.rows.map((row) => TableRow(
                children: List.generate(table.columns.length, (index) => _AiTableCell(value: row[index] == null ? '—' : '${row[index]}')),
              )),
            ],
          ),
        ),
      ),
    ),
    if (table.truncated)
      const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text('仅展示前20条', style: TextStyle(color: AdminPalette.muted, fontSize: 11.5)),
      ),
  ]);
}

class _AiTableCell extends StatelessWidget {
  const _AiTableCell({required this.value, this.header = false});
  final String value;
  final bool header;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    child: Text(
      value,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 12, color: AdminPalette.ink, fontWeight: header ? FontWeight.w700 : FontWeight.w400),
    ),
  );
}

class _AiThinking extends StatelessWidget {
  const _AiThinking();

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerLeft,
    child: Padding(
      padding: EdgeInsets.fromLTRB(16, 4, 0, 16),
      child: Text('思考中...', style: TextStyle(color: AdminPalette.muted, fontSize: 13)),
    ),
  );
}

// ---------------------------------------------------------
// 窄版直角抽屉与底部数据统计
// ---------------------------------------------------------

class _AdminDrawer extends StatefulWidget {
  const _AdminDrawer({required this.session});
  final AdminSession session;

  @override
  State<_AdminDrawer> createState() => _AdminDrawerState();
}

class _AdminDrawerState extends State<_AdminDrawer> {
  int todayOrders = 0;
  int pendingOrders = 0;
  double todayRevenue = 0.0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final result = await widget.session.api.list('/api/orders/admin/all');
      final today = DateTime.now();
      
      final todayList = result.where((o) {
        final date = DateTime.tryParse('${o['created_at']}')?.toLocal();
        return date != null && date.year == today.year && date.month == today.month && date.day == today.day;
      }).toList();

      final pending = result.where((order) => {'pending', 'processing'}.contains(order['status'])).length;
      double revenue = 0.0;
      
      for (final order in todayList) {
        final status = order['status'];
        if ({'processing', 'shipping', 'completed'}.contains(status)) {
          revenue += number(order['total']);
        }
      }

      if (mounted) {
        setState(() {
          todayOrders = todayList.length;
          pendingOrders = pending;
          todayRevenue = revenue;
        });
      }
    } catch (_) {}
  }

  void _open(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final entries = <_DrawerEntry>[
      _DrawerEntry('订单', Icons.receipt_long_outlined, () => OrdersPage(session: widget.session)),
      _DrawerEntry('商品', Icons.inventory_2_outlined, () => ProductsPage(session: widget.session)),
      _DrawerEntry('用户', Icons.people_outline_rounded, () => UsersPage(session: widget.session)),
      _DrawerEntry('价格清算', Icons.bar_chart_rounded, () => SettlementPage(session: widget.session)),
      _DrawerEntry('分类', Icons.account_tree_outlined, () => CategoriesPage(session: widget.session)),
      _DrawerEntry('提货站点', Icons.location_on_outlined, () => PickupSitesPage(session: widget.session)),
      _DrawerEntry('充值审核', Icons.account_balance_wallet_outlined, () => RechargePage(session: widget.session)),
      _DrawerEntry('骑手提现', Icons.delivery_dining_outlined, () => RiderWithdrawalsPage(session: widget.session)),
      _DrawerEntry('优惠券', Icons.confirmation_number_outlined, () => CouponsPage(session: widget.session)),
      _DrawerEntry('拼团', Icons.groups_outlined, () => GroupbuyPage(session: widget.session)),
      _DrawerEntry('轮播图', Icons.photo_library_outlined, () => BannersPage(session: widget.session)),
      _DrawerEntry('设置', Icons.settings_outlined, () => SettingsPage(session: widget.session)),
    ];

    return Drawer(
      width: 240, // 抽屉改窄，看起来更精悍
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero), // 去掉所有圆角，绝对的直角边
      backgroundColor: AdminPalette.canvas,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 22, 22, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SEAOVA', style: TextStyle(color: AdminPalette.ink, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 2.2)),
              SizedBox(height: 5),
              Text('Console Menu', style: TextStyle(color: AdminPalette.muted, fontSize: 11)),
            ]),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: entries.length,
              itemBuilder: (context, i) {
                final entry = entries[i];
                return InkWell(
                  onTap: () => _open(context, entry.page()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    child: Row(
                      children: [
                        Icon(entry.icon, size: 18, color: AdminPalette.muted),
                        const SizedBox(width: 14),
                        Text(entry.label, style: const TextStyle(color: AdminPalette.ink, fontSize: 14, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // 底部数据统计区域
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('今日营收', style: TextStyle(fontSize: 11, color: AdminPalette.muted)),
                const SizedBox(height: 2),
                Text(money(todayRevenue), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AdminPalette.ink, letterSpacing: -0.5)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('今日订单', style: TextStyle(fontSize: 11, color: AdminPalette.muted)),
                          const SizedBox(height: 2),
                          Text('$todayOrders', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AdminPalette.ink)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('待处理', style: TextStyle(fontSize: 11, color: AdminPalette.muted)),
                          const SizedBox(height: 2),
                          Text('$pendingOrders', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: pendingOrders > 0 ? AdminPalette.error : AdminPalette.ink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _DrawerEntry {
  const _DrawerEntry(this.label, this.icon, this.page);
  final String label;
  final IconData icon;
  final Widget Function() page;
}
