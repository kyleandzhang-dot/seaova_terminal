part of '../main.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.session});
  final AdminSession session;

  @override
  Widget build(BuildContext context) {
    final items = [
      MoreItem('用户管理', '角色、商家类型与账号状态', Icons.people_outline_rounded, () => UsersPage(session: session)),
      MoreItem('价格清算', '营业额、成本与毛利', Icons.bar_chart_rounded, () => SettlementPage(session: session)),
      MoreItem('分类管理', '维护两级商品分类', Icons.account_tree_outlined, () => CategoriesPage(session: session)),
      MoreItem('提货站点', '地址、电话与启用状态', Icons.location_on_outlined, () => PickupSitesPage(session: session)),
      MoreItem('充值审核', '确认或驳回积分充值', Icons.account_balance_wallet_outlined, () => RechargePage(session: session)),
      MoreItem('骑手提现', '处理 PayNow 提现申请', Icons.delivery_dining_outlined, () => RiderWithdrawalsPage(session: session)),
      MoreItem('优惠券', '创建、发放与停用优惠券', Icons.confirmation_number_outlined, () => CouponsPage(session: session)),
      MoreItem('拼团管理', '创建活动与配置成团规则', Icons.groups_outlined, () => GroupbuyPage(session: session)),
      MoreItem('轮播图', '上传、排序与配置跳转', Icons.photo_library_outlined, () => BannersPage(session: session)),
      MoreItem('系统设置', '订单通知与退出登录', Icons.settings_outlined, () => SettingsPage(session: session)),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('更多')),
      body: LayoutBuilder(builder: (context, constraints) {
        final compactPhone = constraints.maxWidth < 430;
        final columns = constraints.maxWidth >= 980 ? 4 : constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          padding: EdgeInsets.fromLTRB(compactPhone ? 16 : 24, 16, compactPhone ? 16 : 24, 48),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: compactPhone ? 12 : 16,
            crossAxisSpacing: compactPhone ? 12 : 16,
            childAspectRatio: compactPhone ? 1 : columns >= 3 ? 1.55 : 1.18,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return Material(
              color: AdminPalette.surface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AdminPalette.lineSoft, width: 1.5)), 
              child: InkWell(
                borderRadius: BorderRadius.circular(14), 
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item.page())),
                child: Padding(
                  padding: EdgeInsets.all(compactPhone ? 14 : 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(color: AdminPalette.lineSoft, borderRadius: BorderRadius.circular(12)), 
                      child: Icon(item.icon, size: 20, color: AdminPalette.ink), 
                    ),
                    const Spacer(),
                    Text(item.title, style: const TextStyle(color: AdminPalette.ink, fontSize: 15, fontWeight: FontWeight.w700)), 
                    const SizedBox(height: 6),
                    Text(item.subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminPalette.muted, fontSize: 12, height: 1.4)), 
                  ]),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class UsersPage extends StatefulWidget {
  const UsersPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> users = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); search.addListener(() => setState(() {})); _load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/auth/admin/users'); if (mounted) setState(() => users = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }

  Future<void> _action(String path, {Object? body}) async {
    try { await widget.session.api.request('PATCH', path, body: body); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _editRemark(Map<String, dynamic> user) async {
    final controller = TextEditingController(text: '${user['admin_remark'] ?? ''}');
    final value = await showDialog<String>(context: context, builder: (context) => AlertDialog(scrollable: true, insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24), title: Text('用户备注 · ${user['email']}'), content: SizedBox(width: 460, child: TextField(controller: controller, autofocus: true, minLines: 3, maxLines: 6, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(hintText: '例如：VIP 客户，长期合作'))), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('保存'))]));
    controller.dispose(); if (value == null) return;
    try { await widget.session.api.request('PUT', '/api/auth/admin/users/${user['id']}/remark', body: {'remark': value}); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _editPointsVip(Map<String, dynamic> user) async {
    final points = TextEditingController(text: '${number(user['points']).toInt()}');
    final note = TextEditingController(text: '管理员后台调整');
    DateTime? expiry = DateTime.tryParse('${user['vip_expires_at'] ?? ''}')?.toLocal();
    final value = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text('积分与会员 · ${user['email']}'),
      content: SingleChildScrollView(child: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: points, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '当前积分')), const SizedBox(height: 12), TextField(controller: note, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(labelText: '积分调整原因')), const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () async { final date = await showDatePicker(context: context, initialDate: expiry ?? DateTime.now().add(const Duration(days: 30)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650))); if (date != null) setDialogState(() => expiry = DateTime(date.year, date.month, date.day, 23, 59, 59)); }, icon: const Icon(Icons.workspace_premium_outlined), label: Text(expiry == null ? '设置会员到期日' : '会员至 ${formatDate(expiry!.toIso8601String())}')),
        if (expiry != null) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setDialogState(() => expiry = null), child: const Text('取消会员资格'))),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () { final value = int.tryParse(points.text); if (value == null || value < 0) return; Navigator.pop(context, {'points': value, 'note': note.text.trim(), 'vip_expires_at': expiry?.toUtc().toIso8601String()}); }, child: const Text('保存'))],
    )));
    points.dispose(); note.dispose(); if (value == null) return;
    try { await widget.session.api.request('PATCH', '/api/auth/admin/users/${user['id']}/points', body: {'points': value['points'], 'note': value['note']}); await widget.session.api.request('POST', '/api/vip/admin/set', body: {'user_id': user['id'], 'vip_expires_at': value['vip_expires_at']}); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _deleteUser(Map<String, dynamic> user) async {
    if (user['is_admin'] == true) return showMessage(context, '不能直接删除管理员账号，请先取消管理员权限', error: true);
    if (!await confirmAdminAction(context, title: '永久删除用户', message: '将同时清理 ${user['email']} 的订单、积分、充值、优惠券、专属价格和拼团记录。此操作不可恢复。', confirmText: '永久删除', danger: true)) return;
    try { final result = await widget.session.api.request('DELETE', '/api/auth/admin/users/${user['id']}'); if (mounted) showMessage(context, result is Map ? '${result['message'] ?? '用户已删除'}' : '用户已删除'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.toLowerCase().trim();
    final shown = users.where((u) => q.isEmpty || '${u['email']}'.toLowerCase().contains(q) || '${u['admin_remark'] ?? ''}'.toLowerCase().contains(q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('用户管理')), 
      body: RefreshIndicator(
        onRefresh: _load, 
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40), 
          children: [ 
            TextField(
              controller: search, 
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                hintText: '搜索邮箱或备注',
                isDense: true, 
              )
            ),
            const SizedBox(height: 12),
            if (loading) const LinearProgressIndicator(minHeight: 2),
            if (error != null) ErrorPanel(message: error!, retry: _load),
            ...shown.map((u) => Container(
              margin: const EdgeInsets.only(top: 10), 
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), 
              decoration: BoxDecoration(
                color: AdminPalette.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AdminPalette.lineSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, 
                children: [ 
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18, 
                        backgroundColor: AdminPalette.lineSoft, 
                        foregroundColor: AdminPalette.primary, 
                        child: Text(initials('${u['email'] ?? '?'}'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))
                      ), 
                      const SizedBox(width: 12), 
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start, 
                          children: [
                            Text('${u['email'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)), 
                            if ('${u['admin_remark'] ?? ''}'.isNotEmpty) 
                              Text('${u['admin_remark']}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AdminPalette.muted))
                          ]
                        )
                      ), 
                      StatusPill(status: u['is_banned'] == true ? 'banned' : 'normal'),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        iconSize: 20,
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'remark', child: Text('设置备注')),
                          const PopupMenuItem(value: 'points', child: Text('积分与会员')),
                          const PopupMenuItem(value: 'pricing', child: Text('专属定价')),
                          PopupMenuItem(value: 'merchant', child: Text(u['merchant_type'] == 'wholesale' ? '改为零售商家' : '改为批发商家')),
                          PopupMenuItem(value: 'admin', child: Text(u['is_admin'] == true ? '取消管理员' : '设为管理员')),
                          PopupMenuItem(value: 'rider', child: Text(u['is_rider'] == true ? '取消骑手' : '设为骑手')),
                          PopupMenuItem(value: 'ban', child: Text(u['is_banned'] == true ? '解除封禁' : '封禁用户')),
                          const PopupMenuItem(value: 'delete', child: Text('永久删除')),
                        ], 
                        onSelected: (value) {
                          final id = u['id'];
                          if (value == 'remark') _editRemark(u);
                          if (value == 'points') _editPointsVip(u);
                          if (value == 'pricing') Navigator.push(context, MaterialPageRoute(builder: (_) => UserPricingPage(session: widget.session, user: u)));
                          if (value == 'merchant') _action('/api/auth/admin/users/$id/merchant-type', body: {'merchant_type': u['merchant_type'] == 'wholesale' ? 'retail' : 'wholesale'});
                          if (value == 'admin') _action('/api/auth/admin/users/$id/set-admin?is_admin=${u['is_admin'] != true}');
                          if (value == 'rider') _action('/api/auth/admin/users/$id/set-rider?is_rider=${u['is_rider'] != true}');
                          if (value == 'ban') _action('/api/auth/admin/users/$id/${u['is_banned'] == true ? 'unban' : 'ban'}');
                          if (value == 'delete') _deleteUser(u);
                        }
                      ),
                    ]
                  ), 
                  const SizedBox(height: 10), 
                  Wrap(
                    spacing: 6, 
                    runSpacing: 6, 
                    children: [
                      Tag(text: u['merchant_type'] == 'wholesale' ? '批发商家' : '零售商家'), 
                      if (u['is_admin'] == true) const Tag(text: '管理员'), 
                      if (u['is_rider'] == true) const Tag(text: '骑手'), 
                      Tag(text: '积分 ${number(u['points']).toInt()}', neutral: true),
                      if (u['vip_expires_at'] != null) Tag(text: '会员至 ${formatDate(u['vip_expires_at']).split(' ').first}', neutral: true),
                    ]
                  ), 
                ]
              )
            )),
            if (!loading && shown.isEmpty) const EmptyPanel(icon: Icons.people_outline, text: '没有找到用户'),
          ]
        )
      ),
    );
  }
}

class SettlementPage extends StatefulWidget {
  const SettlementPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<SettlementPage> createState() => _SettlementPageState();
}

class _SettlementPageState extends State<SettlementPage> {
  Map<String, dynamic>? data;
  bool loading = true;
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  String? error;
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final raw = await widget.session.api.request('GET', '/api/orders/admin/settlement?year=${month.year}&month=${month.month}'); if (mounted) setState(() => data = raw is Map ? Map<String, dynamic>.from(raw) : {}); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  @override
  void initState() { super.initState(); _load(); }
  @override
  Widget build(BuildContext context) {
    final selected = data?['selected'] is Map ? Map<String, dynamic>.from(data!['selected']) : <String, dynamic>{};
    return Scaffold(appBar: AppBar(title: const Text('价格清算')), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 48), children: [ 
      OutlinedButton(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: month, firstDate: DateTime(2020), lastDate: DateTime.now()); if (picked != null) { month = DateTime(picked.year, picked.month); _load(); } }, child: Text('${month.year} 年 ${month.month} 月', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))), 
      const SizedBox(height: 16), if (loading) const LinearProgressIndicator(minHeight: 2), if (error != null) ErrorPanel(message: error!, retry: _load), 
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return GridView.count(physics: const NeverScrollableScrollPhysics(), shrinkWrap: true, crossAxisCount: wide ? 4 : 2, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: wide ? 1.28 : 1.16, children: [ 
          MetricCard(label: '营业额', value: money(selected['revenue']), icon: Icons.payments_outlined, tint: AdminPalette.primary),
          MetricCard(label: '毛利', value: '${selected['profit_is_estimated'] == true ? '≈' : ''}${money(selected['gross_profit'])}', icon: Icons.trending_up_rounded, tint: AdminPalette.ink),
          MetricCard(label: '商品成本', value: money(selected['product_cost']), icon: Icons.inventory_2_outlined, tint: AdminPalette.muted),
          MetricCard(label: '配送成本', value: money(selected['delivery_cost']), icon: Icons.delivery_dining_outlined, tint: AdminPalette.muted),
        ]);
      }),
      const SizedBox(height: 24), Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [KeyValue(label: '毛利率', value: '${number(selected['margin_rate']).toStringAsFixed(2)}%', strong: true), const Divider(), KeyValue(label: '完成订单', value: '${selected['completed_orders'] ?? 0} 单'), const Divider(), KeyValue(label: '售出件数', value: '${selected['items_sold'] ?? 0} 件')]))), 
      const SizedBox(height: 28), const SectionTitle('本月订单明细'), const SizedBox(height: 14), 
      ...listMap(data?['orders']).map((o) => Padding(padding: const EdgeInsets.only(bottom: 14), child: Card(child: ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), title: Text('${o['order_no'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)), subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(formatDate(o['completed_at']))), trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [Text(money(o['gross_profit']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AdminPalette.primary)), const SizedBox(height: 2), Text('毛利', style: TextStyle(color: AdminPalette.muted, fontSize: 11))]))))), 
    ])));
  }
}

class ReviewPage extends StatefulWidget {
  const ReviewPage({super.key, required this.session, required this.title, required this.path, required this.confirmPath, required this.rejectPath, this.patchBody = false});
  final AdminSession session;
  final String title;
  final String path;
  final String Function(dynamic id) confirmPath;
  final String Function(dynamic id) rejectPath;
  final bool patchBody;
  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list(widget.path); if (mounted) setState(() => items = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  Future<void> _review(Map<String, dynamic> item, bool approve) async { try { final method = widget.patchBody ? 'PATCH' : 'POST'; final body = widget.patchBody ? {'status': approve ? 'paid' : 'rejected', 'note': approve ? '后台已确认 PayNow 转账' : '后台驳回'} : null; await widget.session.api.request(method, approve ? widget.confirmPath(item['id']) : widget.rejectPath(item['id']), body: body); showMessage(context, approve ? '已通过' : '已驳回'); _load(); } catch (e) { showMessage(context, e.toString(), error: true); } }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.title)), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 48), children: [ 
    if (loading) const LinearProgressIndicator(minHeight: 2), if (error != null) ErrorPanel(message: error!, retry: _load),
    ...items.map((e) => Padding(padding: const EdgeInsets.only(top: 16), child: Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ 
      Row(children: [Expanded(child: Text('${e['email'] ?? e['rider_email'] ?? e['user_email'] ?? e['order_no'] ?? '申请 #${e['id']}'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))), StatusPill(status: '${e['status'] ?? 'pending'}')]), 
      const SizedBox(height: 12), Text('金额：${money(e['amount'] ?? e['withdraw_amount'])}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AdminPalette.primary)), 
      if (e['paynow_phone'] != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('PayNow：${e['paynow_phone']}', style: const TextStyle(color: AdminPalette.muted))), 
      const SizedBox(height: 6), 
      Text(formatDate(e['created_at']), style: const TextStyle(color: AdminPalette.subtle, fontSize: 12)),
      if (e['status'] == 'pending') Padding(padding: const EdgeInsets.only(top: 16), child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [OutlinedButton(onPressed: () => _review(e, false), child: const Text('驳回')), const SizedBox(width: 12), FilledButton(onPressed: () => _review(e, true), child: const Text('通过'))])), 
    ]))))),
    if (!loading && items.isEmpty) const EmptyPanel(icon: Icons.task_alt_rounded, text: '暂无待处理申请'),
  ])));
}

class GenericListPage extends StatefulWidget {
  const GenericListPage({super.key, required this.session, required this.title, required this.path, required this.icon, required this.fields});
  final AdminSession session;
  final String title;
  final String path;
  final IconData icon;
  final List<String> fields;
  @override
  State<GenericListPage> createState() => _GenericListPageState();
}

class _GenericListPageState extends State<GenericListPage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await widget.session.api.list(widget.path);
      if (mounted) setState(() => items = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 48), 
        children: [
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (error != null) ErrorPanel(message: error!, retry: _load),
          ...items.indexed.map((entry) {
            final e = entry.$2;
            final detail = widget.fields
                .skip(1)
                .where((f) => e[f] != null && '${e[f]}'.isNotEmpty)
                .map((f) => '${fieldLabel[f] ?? f}：${e[f]}')
                .join('  ·  ');
            return Container(
              margin: const EdgeInsets.only(bottom: 16), 
              padding: const EdgeInsets.all(20), 
              decoration: BoxDecoration(color: AdminPalette.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AdminPalette.lineSoft, width: 1.5)), 
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstUseful(e, widget.fields),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600), 
                        ),
                        if (detail.isNotEmpty) ...[
                          const SizedBox(height: 8), 
                          Text(detail, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), 
                        ],
                      ],
                    ),
                  ),
                  if (e.containsKey('is_active')) ...[
                    const SizedBox(width: 16), 
                    StatusPill(status: e['is_active'] == true ? 'normal' : 'off'),
                  ],
                ],
              ),
            );
          }),
          if (!loading && items.isEmpty) EmptyPanel(icon: widget.icon, text: '暂无数据'),
        ],
      ),
    ),
  );
}

Future<bool> confirmAdminAction(BuildContext context, {required String title, required String message, String confirmText = '确认', bool danger = false}) async {
  return await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(title),
      content: Text(message, style: const TextStyle(height: 1.55)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('取消')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AdminPalette.error) : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmText),
        ),
      ],
    ),
  ) ?? false;
}

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  List<Map<String, dynamic>> categories = [];
  bool loading = true;
  String? error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final data = await widget.session.api.list('/api/categories/admin/tree');
      if (mounted) setState(() => categories = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Map<String, dynamic>? _find(int id) {
    for (final primary in categories) {
      if (intValue(primary['id']) == id) return primary;
      for (final child in listMap(primary['children'])) {
        if (intValue(child['id']) == id) return child;
      }
    }
    return null;
  }

  Future<void> _edit({Map<String, dynamic>? item, int? parentId}) async {
    final name = TextEditingController(text: '${item?['name'] ?? ''}');
    final sort = TextEditingController(text: '${item?['sort_order'] ?? 0}');
    int? selectedParent = intValue(item?['parent_id']) ?? parentId;
    final level = intValue(item?['level']);
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        title: Text(item == null ? (parentId == null ? '新增分类' : '新增二级分类') : '编辑分类'),
        content: SizedBox(width: 480, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: '分类名称')),
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            value: selectedParent,
            decoration: const InputDecoration(labelText: '上级分类'),
            items: [
              if (level != 2) const DropdownMenuItem<int?>(value: null, child: Text('无 · 一级分类')),
              ...categories.map((e) => DropdownMenuItem<int?>(value: intValue(e['id']), enabled: e['is_active'] != false || intValue(e['id']) == selectedParent, child: Text('${e['name']}${e['is_active'] == false ? '（已停用）' : ''}'))),
            ],
            onChanged: level == 1 ? null : (value) => setDialogState(() => selectedParent = value),
          ),
          const SizedBox(height: 14),
          TextField(controller: sort, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '排序 · 数字越小越靠前')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(onPressed: () {
            if (name.text.trim().isEmpty) return;
            Navigator.pop(context, {'name': name.text.trim(), 'parent_id': selectedParent, 'sort_order': int.tryParse(sort.text) ?? 0});
          }, child: const Text('保存')),
        ],
      )),
    );
    name.dispose(); sort.dispose();
    if (result == null) return;
    try {
      final id = intValue(item?['id']);
      await widget.session.api.request(id == null ? 'POST' : 'PUT', id == null ? '/api/categories' : '/api/categories/$id', body: result);
      if (mounted) showMessage(context, '分类已保存');
      await _load();
    } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _toggle(Map<String, dynamic> item) async {
    final id = intValue(item['id']);
    if (id == null) return;
    final next = item['is_active'] != true;
    try {
      await widget.session.api.request('PATCH', '/api/categories/$id/status?is_active=$next');
      await _load();
    } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = intValue(item['id']);
    if (id == null || !await confirmAdminAction(context, title: '删除分类', message: '确定删除“${item['name']}”吗？存在子分类或已绑定商品时，后端会拒绝删除。', confirmText: '删除', danger: true)) return;
    try {
      await widget.session.api.request('DELETE', '/api/categories/$id');
      await _load();
    } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  @override
  Widget build(BuildContext context) {
    final children = categories.expand((e) => listMap(e['children'])).toList();
    final disabled = [...categories, ...children].where((e) => e['is_active'] == false).length;
    return Scaffold(
      appBar: AppBar(title: const Text('分类管理'), actions: [IconButton(onPressed: () => _edit(), tooltip: '新增一级分类', icon: const Icon(Icons.add_rounded))]),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), children: [
        const Text('商品只能绑定二级分类。一级分类负责分组，停用一级分类前请先检查其下商品。', style: TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)),
        const SizedBox(height: 16),
        Row(children: [Expanded(child: _CompactMetric('一级分类', '${categories.length}')), const SizedBox(width: 10), Expanded(child: _CompactMetric('二级分类', '${children.length}')), const SizedBox(width: 10), Expanded(child: _CompactMetric('已停用', '$disabled'))]),
        if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
        ...categories.map((primary) => Padding(padding: const EdgeInsets.only(top: 14), child: Card(child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(18, 14, 8, 14), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${primary['name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), const SizedBox(height: 4), Text('排序 ${primary['sort_order'] ?? 0} · ${primary['product_count'] ?? 0} 件商品', style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5))])),
            StatusPill(status: primary['is_active'] == true ? 'normal' : 'off'),
            PopupMenuButton<String>(onSelected: (value) { if (value == 'child') _edit(parentId: intValue(primary['id'])); if (value == 'edit') _edit(item: primary); if (value == 'toggle') _toggle(primary); if (value == 'delete') _delete(primary); }, itemBuilder: (_) => [const PopupMenuItem(value: 'child', child: Text('新增二级分类')), const PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'toggle', child: Text(primary['is_active'] == true ? '停用' : '启用')), const PopupMenuItem(value: 'delete', child: Text('删除'))]),
          ])),
          const Divider(),
          if (listMap(primary['children']).isEmpty) const Padding(padding: EdgeInsets.all(18), child: Align(alignment: Alignment.centerLeft, child: Text('暂无二级分类', style: TextStyle(color: AdminPalette.subtle, fontSize: 13)))),
          ...listMap(primary['children']).map((child) => ListTile(
            contentPadding: const EdgeInsets.only(left: 28, right: 8),
            title: Text('${child['name']}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('排序 ${child['sort_order'] ?? 0} · ${child['product_count'] ?? 0} 件商品'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [StatusPill(status: child['is_active'] == true ? 'normal' : 'off'), PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') _edit(item: child); if (value == 'toggle') _toggle(child); if (value == 'delete') _delete(child); }, itemBuilder: (_) => [const PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'toggle', child: Text(child['is_active'] == true ? '停用' : '启用')), const PopupMenuItem(value: 'delete', child: Text('删除'))])]),
          )),
        ])))),
        if (!loading && categories.isEmpty) const EmptyPanel(icon: Icons.account_tree_outlined, text: '暂无分类'),
      ])),
    );
  }
}

class PickupSitesPage extends StatefulWidget {
  const PickupSitesPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<PickupSitesPage> createState() => _PickupSitesPageState();
}

class _PickupSitesPageState extends State<PickupSitesPage> {
  List<Map<String, dynamic>> sites = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/pickup-sites/admin'); if (mounted) setState(() => sites = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }

  Future<void> _edit([Map<String, dynamic>? site]) async {
    final name = TextEditingController(text: '${site?['name'] ?? ''}');
    final address = TextEditingController(text: '${site?['address'] ?? ''}');
    final phone = TextEditingController(text: '${site?['phone'] ?? ''}');
    final remark = TextEditingController(text: '${site?['remark'] ?? ''}');
    final sort = TextEditingController(text: '${site?['sort_order'] ?? 0}');
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(site == null ? '新增提货站点' : '编辑提货站点'),
      content: SingleChildScrollView(child: SizedBox(width: 500, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: '站点名称 *')), const SizedBox(height: 12),
        TextField(controller: address, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: '提货地址 *')), const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: '联系电话 *')), const SizedBox(height: 12),
        TextField(controller: remark, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: '备注')), const SizedBox(height: 12),
        TextField(controller: sort, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '排序')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () { if (name.text.trim().isEmpty || address.text.trim().isEmpty || phone.text.trim().isEmpty) return; Navigator.pop(context, {'name': name.text.trim(), 'address': address.text.trim(), 'phone': phone.text.trim(), 'remark': remark.text.trim(), 'sort_order': int.tryParse(sort.text) ?? 0}); }, child: const Text('保存'))],
    ));
    name.dispose(); address.dispose(); phone.dispose(); remark.dispose(); sort.dispose();
    if (body == null) return;
    try { final id = intValue(site?['id']); await widget.session.api.request(id == null ? 'POST' : 'PUT', id == null ? '/api/pickup-sites' : '/api/pickup-sites/$id', body: body); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _toggle(Map<String, dynamic> site) async {
    final id = intValue(site['id']); if (id == null) return;
    final next = site['is_active'] != true;
    if (!next && number(site['product_count']) > 0 && !await confirmAdminAction(context, title: '停用站点', message: '该站点还有 ${site['product_count']} 个商品。停用后这些商品将无法产生新订单。')) return;
    try { await widget.session.api.request('PATCH', '/api/pickup-sites/$id/status?is_active=$next'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _delete(Map<String, dynamic> site) async {
    final id = intValue(site['id']); if (id == null || !await confirmAdminAction(context, title: '删除站点', message: '确定删除“${site['name']}”吗？已绑定商品时后端会拒绝删除。', confirmText: '删除', danger: true)) return;
    try { await widget.session.api.request('DELETE', '/api/pickup-sites/$id'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  @override
  Widget build(BuildContext context) {
    final active = sites.where((e) => e['is_active'] == true).length;
    final unassigned = sites.where((e) => e['name'] == '待分配站点').fold<double>(0, (sum, e) => sum + number(e['product_count'])).toInt();
    return Scaffold(appBar: AppBar(title: const Text('提货站点'), actions: [IconButton(onPressed: () => _edit(), icon: const Icon(Icons.add_rounded))]), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), children: [
      const Text('站点表示商品实际提货位置，不影响批发或零售身份。同一订单可以包含多个站点。', style: TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), const SizedBox(height: 16),
      Row(children: [Expanded(child: _CompactMetric('全部站点', '${sites.length}')), const SizedBox(width: 10), Expanded(child: _CompactMetric('启用站点', '$active')), const SizedBox(width: 10), Expanded(child: _CompactMetric('待分配商品', '$unassigned'))]),
      if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)), if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
      ...sites.map((site) => Padding(padding: const EdgeInsets.only(top: 14), child: Card(child: Padding(padding: const EdgeInsets.fromLTRB(18, 16, 8, 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.location_on_outlined, size: 19, color: AdminPalette.muted)), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${site['name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)), const SizedBox(height: 7), Text('${site['address'] ?? '—'}', style: const TextStyle(fontSize: 13, height: 1.4)), const SizedBox(height: 4), Text('${site['phone'] ?? '—'} · ${site['product_count'] ?? 0} 件商品 · 排序 ${site['sort_order'] ?? 0}', style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5)), if ('${site['remark'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('${site['remark']}', style: const TextStyle(color: AdminPalette.muted, fontSize: 12)))])),
        StatusPill(status: site['is_active'] == true ? 'normal' : 'off'), PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') _edit(site); if (value == 'toggle') _toggle(site); if (value == 'delete') _delete(site); }, itemBuilder: (_) => [const PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'toggle', child: Text(site['is_active'] == true ? '停用' : '启用')), const PopupMenuItem(value: 'delete', child: Text('删除'))]),
      ]))))),
      if (!loading && sites.isEmpty) const EmptyPanel(icon: Icons.location_on_outlined, text: '暂无提货站点'),
    ])));
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: AdminPalette.surface, border: Border.all(color: AdminPalette.line), borderRadius: BorderRadius.circular(8)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: AdminPalette.muted)), const SizedBox(height: 6), Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700))]));
}

class RechargePage extends StatefulWidget {
  const RechargePage({super.key, required this.session});
  final AdminSession session;
  @override
  State<RechargePage> createState() => _RechargePageState();
}

class _RechargePageState extends State<RechargePage> {
  List<Map<String, dynamic>> items = [];
  Map<int, String> users = {};
  bool loading = true;
  bool acting = false;
  String filter = '';
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final data = await Future.wait([widget.session.api.list('/api/points/recharge/admin/all'), widget.session.api.list('/api/auth/admin/users')]);
      data[0].sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      if (mounted) setState(() { items = data[0]; users = {for (final user in data[1]) if (intValue(user['id']) != null) intValue(user['id'])!: '${user['email'] ?? '#${user['id']}'}'}; });
    } catch (e) { if (mounted) setState(() => error = e.toString()); }
    finally { if (mounted) setState(() => loading = false); }
  }
  Future<void> _review(Map<String, dynamic> item, bool approve) async {
    final action = approve ? '通过' : '驳回';
    final message = approve
        ? '确认已收到 ${money(item['amount'])}，付款码 ${item['pay_code'] ?? '—'}？通过后将立即为用户增加 ${item['points'] ?? 0} 积分，且不可撤销。'
        : '确定驳回这笔 ${money(item['amount'])} 的充值？驳回后不会增加积分。';
    if (!await confirmAdminAction(context, title: '$action充值', message: message, confirmText: action, danger: !approve)) return;
    setState(() => acting = true);
    try { await widget.session.api.request('POST', '/api/points/recharge/admin/${item['id']}/${approve ? 'confirm' : 'reject'}'); if (mounted) showMessage(context, approve ? '充值已通过，积分已到账' : '充值已驳回'); await _load(); }
    catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
    finally { if (mounted) setState(() => acting = false); }
  }
  @override
  Widget build(BuildContext context) {
    final shown = filter.isEmpty ? items : items.where((e) => e['status'] == filter).toList();
    return Scaffold(appBar: AppBar(title: const Text('充值审核')), body: RefreshIndicator(onRefresh: _load, child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
      SliverToBoxAdapter(child: SizedBox(height: 58, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), children: [StatusChip(text: '全部', selected: filter.isEmpty, count: items.length, onTap: () => setState(() => filter = '')), for (final status in const {'pending': '待审核', 'paid': '已通过', 'rejected': '已驳回'}.entries) StatusChip(text: status.value, selected: filter == status.key, count: items.where((e) => e['status'] == status.key).length, onTap: () => setState(() => filter = status.key))]))),
      if (loading) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
      if (error != null) SliverPadding(padding: const EdgeInsets.all(20), sliver: SliverToBoxAdapter(child: ErrorPanel(message: error!, retry: _load))),
      if (!loading && shown.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: EmptyPanel(icon: Icons.account_balance_wallet_outlined, text: '暂无充值记录')),
      SliverPadding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), sliver: SliverList.separated(itemCount: shown.length, separatorBuilder: (_, __) => const SizedBox(height: 12), itemBuilder: (_, index) { final item = shown[index]; return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(users[intValue(item['user_id'])] ?? '用户 #${item['user_id']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))), StatusPill(status: '${item['status'] ?? 'pending'}')]), const SizedBox(height: 14),
        Row(children: [Expanded(child: _ReviewDatum('充值金额', money(item['amount']))), Expanded(child: _ReviewDatum('到账积分', '${item['points'] ?? 0}')), Expanded(child: _ReviewDatum('付款码', '${item['pay_code'] ?? '—'}', emphasize: true))]),
        const SizedBox(height: 12), Text('充值单 #${item['id']} · ${formatDate(item['created_at'])}', style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5)),
        if (item['status'] == 'pending') Padding(padding: const EdgeInsets.only(top: 16), child: Row(children: [Expanded(child: OutlinedButton(onPressed: acting ? null : () => _review(item, false), child: const Text('驳回'))), const SizedBox(width: 10), Expanded(child: FilledButton(onPressed: acting ? null : () => _review(item, true), child: const Text('确认收款')))])),
      ]))); }))
    ])));
  }
}

class RiderWithdrawalsPage extends StatefulWidget {
  const RiderWithdrawalsPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<RiderWithdrawalsPage> createState() => _RiderWithdrawalsPageState();
}

class _RiderWithdrawalsPageState extends State<RiderWithdrawalsPage> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  bool acting = false;
  String filter = '';
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/riders/admin/withdrawals'); data.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}')); if (mounted) setState(() => items = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  Future<void> _review(Map<String, dynamic> item, String status) async {
    final paid = status == 'paid';
    final message = paid ? '请先完成向 ${item['paynow_phone'] ?? '该骑手'} 转账 ${money(item['amount'])}。确认后系统只会标记为已付款，不会自动发起 PayNow。' : '确定驳回 ${money(item['amount'])} 的提现？金额将自动退回骑手可提现余额。';
    if (!await confirmAdminAction(context, title: paid ? '确认已经转账' : '驳回提现', message: message, confirmText: paid ? '已完成转账' : '驳回', danger: !paid)) return;
    setState(() => acting = true);
    try { await widget.session.api.request('PATCH', '/api/riders/admin/withdrawals/${item['id']}', body: {'status': status, 'note': paid ? '后台已确认 PayNow 转账' : '后台驳回提现'}); await _load(); }
    catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
    finally { if (mounted) setState(() => acting = false); }
  }
  @override
  Widget build(BuildContext context) {
    final shown = filter.isEmpty ? items : items.where((e) => e['status'] == filter).toList();
    return Scaffold(appBar: AppBar(title: const Text('骑手提现')), body: RefreshIndicator(onRefresh: _load, child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
      SliverToBoxAdapter(child: SizedBox(height: 58, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), children: [StatusChip(text: '全部', selected: filter.isEmpty, count: items.length, onTap: () => setState(() => filter = '')), for (final status in const {'pending': '待处理', 'paid': '已付款', 'rejected': '已驳回'}.entries) StatusChip(text: status.value, selected: filter == status.key, count: items.where((e) => e['status'] == status.key).length, onTap: () => setState(() => filter = status.key))]))),
      if (loading) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)), if (error != null) SliverPadding(padding: const EdgeInsets.all(20), sliver: SliverToBoxAdapter(child: ErrorPanel(message: error!, retry: _load))), if (!loading && shown.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: EmptyPanel(icon: Icons.delivery_dining_outlined, text: '暂无提现申请')),
      SliverPadding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), sliver: SliverList.separated(itemCount: shown.length, separatorBuilder: (_, __) => const SizedBox(height: 12), itemBuilder: (_, index) { final item = shown[index]; return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text('${item['rider_email'] ?? '骑手 #${item['rider_id'] ?? item['id']}'}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))), StatusPill(status: '${item['status'] ?? 'pending'}')]), const SizedBox(height: 14),
        Row(children: [Expanded(child: _ReviewDatum('提现金额', money(item['amount'] ?? item['withdraw_amount']))), Expanded(child: _ReviewDatum('PayNow 手机', '${item['paynow_phone'] ?? '—'}', emphasize: true))]),
        const SizedBox(height: 12), Text(formatDate(item['created_at']), style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5)), if ('${item['admin_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${item['admin_note']}', style: const TextStyle(color: AdminPalette.muted, fontSize: 12))),
        if (item['status'] == 'pending') Padding(padding: const EdgeInsets.only(top: 16), child: Row(children: [Expanded(child: OutlinedButton(onPressed: acting ? null : () => _review(item, 'rejected'), child: const Text('驳回并退回余额'))), const SizedBox(width: 10), Expanded(child: FilledButton(onPressed: acting ? null : () => _review(item, 'paid'), child: const Text('已完成转账')))])),
      ]))); }))
    ])));
  }
}

class _ReviewDatum extends StatelessWidget {
  const _ReviewDatum(this.label, this.value, {this.emphasize = false});
  final String label;
  final String value;
  final bool emphasize;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 10.5, color: AdminPalette.muted)), const SizedBox(height: 4), Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: emphasize ? 16 : 14.5, letterSpacing: emphasize ? 1 : 0, fontWeight: FontWeight.w700))]);
}

class BannersPage extends StatefulWidget {
  const BannersPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<BannersPage> createState() => _BannersPageState();
}

class _BannersPageState extends State<BannersPage> {
  List<Map<String, dynamic>> banners = [];
  bool loading = true;
  bool uploading = false;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/banners/admin'); data.sort((a, b) => number(a['sort_order']).compareTo(number(b['sort_order']))); if (mounted) setState(() => banners = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  Future<void> _upload() async {
    final remaining = 10 - banners.length;
    if (remaining <= 0) return showMessage(context, '轮播图最多 10 张', error: true);
    final files = await pickUploadAssets(extensions: const ['jpg', 'jpeg', 'png', 'webp']);
    if (files.isEmpty) return;
    if (files.length > remaining) return showMessage(context, '最多还能上传 $remaining 张', error: true);
    setState(() => uploading = true);
    var success = 0;
    try { for (final file in files) { await widget.session.api.upload('/api/banners/upload', file); success++; } if (mounted) showMessage(context, '已上传 $success 张轮播图'); await _load(); }
    catch (e) { if (mounted) showMessage(context, '已成功 $success 张；其余上传失败：$e', error: true); await _load(); }
    finally { if (mounted) setState(() => uploading = false); }
  }
  Future<void> _saveLink(Map<String, dynamic> banner) async {
    final controller = TextEditingController(text: '${banner['link_url'] ?? ''}');
    final link = await showDialog<String>(context: context, builder: (context) => AlertDialog(scrollable: true, insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24), title: const Text('轮播图跳转链接'), content: SizedBox(width: 480, child: TextField(controller: controller, autofocus: true, keyboardType: TextInputType.url, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(hintText: '/search 或 https://...'))), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('保存'))]));
    controller.dispose(); if (link == null) return;
    try { await widget.session.api.request('PUT', '/api/banners/${banner['id']}', body: {'link_url': link}); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }
  Future<void> _toggle(Map<String, dynamic> banner) async { try { await widget.session.api.request('PUT', '/api/banners/${banner['id']}', body: {'is_active': banner['is_active'] != true}); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  Future<void> _move(int index, int direction) async {
    final target = index + direction; if (target < 0 || target >= banners.length) return;
    final copy = banners.map((e) => {...e}).toList();
    final moved = copy.removeAt(index); copy.insert(target, moved);
    final body = <Map<String, dynamic>>[]; for (var i = 0; i < copy.length; i++) { body.add({'id': copy[i]['id'], 'sort_order': i}); }
    try { await widget.session.api.request('PUT', '/api/banners/reorder/batch', body: body); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }
  Future<void> _delete(Map<String, dynamic> banner) async { if (!await confirmAdminAction(context, title: '删除轮播图', message: '此操作会永久删除图片，确定继续吗？', confirmText: '删除', danger: true)) return; try { await widget.session.api.request('DELETE', '/api/banners/${banner['id']}'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('首页轮播图')), floatingActionButton: FloatingActionButton.extended(onPressed: uploading ? null : _upload, icon: uploading ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white)) : const Icon(Icons.add_photo_alternate_outlined), label: Text(uploading ? '上传中' : '上传图片')), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
    const Text('建议使用 16:9（如 1920×1080），支持 JPG、PNG、WebP，最多 10 张。可设置跳转链接、启停和排序。', style: TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)), if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
    ...banners.indexed.map((entry) { final index = entry.$1; final banner = entry.$2; return Padding(padding: const EdgeInsets.only(top: 14), child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      AspectRatio(aspectRatio: 16 / 9, child: ClipRRect(borderRadius: BorderRadius.circular(6), child: RemoteImage(session: widget.session, raw: banner['image_url']))), const SizedBox(height: 12),
      Row(children: [StatusPill(status: banner['is_active'] == true ? 'normal' : 'off'), const SizedBox(width: 10), Expanded(child: Text('${banner['link_url'] ?? '未设置跳转链接'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminPalette.muted, fontSize: 12))), PopupMenuButton<String>(onSelected: (value) { if (value == 'link') _saveLink(banner); if (value == 'toggle') _toggle(banner); if (value == 'up') _move(index, -1); if (value == 'down') _move(index, 1); if (value == 'delete') _delete(banner); }, itemBuilder: (_) => [const PopupMenuItem(value: 'link', child: Text('设置跳转链接')), PopupMenuItem(value: 'toggle', child: Text(banner['is_active'] == true ? '停用' : '启用')), PopupMenuItem(value: 'up', enabled: index > 0, child: const Text('上移')), PopupMenuItem(value: 'down', enabled: index < banners.length - 1, child: const Text('下移')), const PopupMenuItem(value: 'delete', child: Text('删除'))])]),
    ])))); }), if (!loading && banners.isEmpty) const EmptyPanel(icon: Icons.photo_library_outlined, text: '暂无轮播图'),
  ])));
}

class CouponsPage extends StatefulWidget {
  const CouponsPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<CouponsPage> createState() => _CouponsPageState();
}

class _CouponsPageState extends State<CouponsPage> {
  List<Map<String, dynamic>> coupons = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/coupons/admin/batches'); if (mounted) setState(() => coupons = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }

  Future<void> _edit([Map<String, dynamic>? coupon]) async {
    final name = TextEditingController(text: '${coupon?['name'] ?? ''}');
    final minAmount = TextEditingController(text: coupon == null ? '' : '${coupon['min_amount'] ?? 0}');
    final discount = TextEditingController(text: coupon == null ? '' : '${coupon['discount'] ?? 0}');
    final totalLimit = TextEditingController(text: coupon?['total_limit'] == null ? '' : '${coupon!['total_limit']}');
    final perUser = TextEditingController(text: '${coupon?['per_user_limit'] ?? 1}');
    var active = coupon?['is_active'] != false;
    DateTime? expires = DateTime.tryParse('${coupon?['expires_at'] ?? ''}')?.toLocal();
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(coupon == null ? '新建优惠券' : '编辑优惠券'),
      content: SingleChildScrollView(child: SizedBox(width: 520, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: '优惠券名称 *')), const SizedBox(height: 12),
        ResponsiveFieldPair(first: TextField(controller: minAmount, keyboardType: const TextInputType.numberWithOptions(decimal: true), textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '满多少可用', prefixText: 'S\$ ')), second: TextField(controller: discount, keyboardType: const TextInputType.numberWithOptions(decimal: true), textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '减多少', prefixText: 'S\$ '))), const SizedBox(height: 12),
        ResponsiveFieldPair(first: TextField(controller: totalLimit, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '总张数上限', hintText: '留空表示不限')), second: TextField(controller: perUser, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '每人限领'))), const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () async { final date = await showDatePicker(context: context, initialDate: expires ?? DateTime.now().add(const Duration(days: 30)), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 3650))); if (date == null || !context.mounted) return; final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(expires ?? DateTime.now())); if (time != null) setDialogState(() => expires = DateTime(date.year, date.month, date.day, time.hour, time.minute)); }, icon: const Icon(Icons.event_outlined, size: 18), label: Text(expires == null ? '设置过期时间 · 当前永久有效' : '有效至 ${formatDate(expires!.toIso8601String())}')), const SizedBox(height: 4),
        if (expires != null) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => setDialogState(() => expires = null), child: const Text('改为永久有效'))),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('启用'), subtitle: const Text('停用后不能继续发放，已发出的券不受影响'), value: active, onChanged: (value) => setDialogState(() => active = value)),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () { final minimum = double.tryParse(minAmount.text); final off = double.tryParse(discount.text); final per = int.tryParse(perUser.text) ?? 1; if (name.text.trim().isEmpty || minimum == null || minimum < 0 || off == null || off <= 0 || per < 1) return; Navigator.pop(context, {'name': name.text.trim(), 'min_amount': minimum, 'discount': off, 'total_limit': totalLimit.text.trim().isEmpty ? null : int.tryParse(totalLimit.text), 'per_user_limit': per, 'is_active': active, 'expires_at': expires?.toUtc().toIso8601String()}); }, child: const Text('保存'))],
    )));
    name.dispose(); minAmount.dispose(); discount.dispose(); totalLimit.dispose(); perUser.dispose();
    if (body == null) return;
    try { final id = intValue(coupon?['id']); await widget.session.api.request(id == null ? 'POST' : 'PATCH', id == null ? '/api/coupons/admin/batches' : '/api/coupons/admin/batches/$id', body: body); await _load(); if (mounted) showMessage(context, id == null ? '优惠券已创建，可以开始发放' : '优惠券已更新'); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _issue(Map<String, dynamic> coupon) async {
    var scope = 'all';
    final emails = TextEditingController();
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text('发放 · ${coupon['name']}'),
      content: SizedBox(width: 500, child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(value: scope, decoration: const InputDecoration(labelText: '发放对象'), items: const [DropdownMenuItem(value: 'all', child: Text('全体用户')), DropdownMenuItem(value: 'users', child: Text('指定用户'))], onChanged: (value) => setDialogState(() => scope = value ?? 'all')),
        if (scope == 'users') ...[const SizedBox(height: 12), TextField(controller: emails, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: '用户邮箱', hintText: '每行一个，或用逗号分隔'))],
        const SizedBox(height: 12), const Text('已持有该券且未使用、未过期的用户会自动跳过。', style: TextStyle(color: AdminPalette.muted, fontSize: 12, height: 1.5)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () { final targets = emails.text.split(RegExp(r'[\n,，、;；]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList(); if (scope == 'users' && targets.isEmpty) return; Navigator.pop(context, {'scope': scope, 'emails': scope == 'users' ? targets : null}); }, child: const Text('确认发放'))],
    )));
    emails.dispose(); if (body == null) return;
    final targetCount = body['emails'] is List ? (body['emails'] as List).length : 0;
    if (!await confirmAdminAction(context, title: '确认发放', message: scope == 'all' ? '优惠券将发给所有符合条件的用户。确定继续吗？' : '优惠券将发给指定的 $targetCount 位用户。确定继续吗？')) return;
    try { final result = await widget.session.api.request('POST', '/api/coupons/admin/batches/${coupon['id']}/issue', body: body); if (mounted) showMessage(context, result is Map ? '${result['message'] ?? '发放完成'}' : '发放完成'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _toggle(Map<String, dynamic> coupon) async { final body = {'name': coupon['name'], 'min_amount': coupon['min_amount'], 'discount': coupon['discount'], 'total_limit': coupon['total_limit'], 'per_user_limit': coupon['per_user_limit'], 'is_active': coupon['is_active'] != true, 'expires_at': coupon['expires_at']}; try { await widget.session.api.request('PATCH', '/api/coupons/admin/batches/${coupon['id']}', body: body); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  Future<void> _delete(Map<String, dynamic> coupon) async { if (!await confirmAdminAction(context, title: '删除优惠券', message: '已发放但未使用的券也会一并作废，此操作不可恢复。', confirmText: '删除', danger: true)) return; try { await widget.session.api.request('DELETE', '/api/coupons/admin/batches/${coupon['id']}'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('优惠券'), actions: [IconButton(onPressed: () => _edit(), icon: const Icon(Icons.add_rounded))]), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), children: [
    const Text('先创建规则，再单独发放。编辑规则不会改变已经发到用户账户里的优惠券。', style: TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)), if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
    ...coupons.map((coupon) { final expires = DateTime.tryParse('${coupon['expires_at'] ?? ''}'); final expired = expires != null && expires.isBefore(DateTime.now()); final soldOut = coupon['total_limit'] != null && number(coupon['issued_count']) >= number(coupon['total_limit']); final available = coupon['is_active'] == true && !expired && !soldOut; return Padding(padding: const EdgeInsets.only(top: 14), child: Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text('${coupon['name']}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))), StatusPill(status: available ? 'normal' : coupon['is_active'] == false ? 'off' : expired ? 'refunded' : 'pending'), PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') _edit(coupon); if (value == 'toggle') _toggle(coupon); if (value == 'delete') _delete(coupon); }, itemBuilder: (_) => [const PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'toggle', child: Text(coupon['is_active'] == true ? '停用' : '启用')), const PopupMenuItem(value: 'delete', child: Text('删除'))])]), const SizedBox(height: 10),
      Text('满 ${money(coupon['min_amount'])} 减 ${money(coupon['discount'])}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [Tag(text: '已发 ${coupon['issued_count'] ?? 0}${coupon['total_limit'] == null ? '' : ' / ${coupon['total_limit']}'}', neutral: true), Tag(text: '已用 ${coupon['used_count'] ?? 0}', neutral: true), Tag(text: '每人 ${coupon['per_user_limit'] ?? 1} 张', neutral: true), Tag(text: coupon['expires_at'] == null ? '永久有效' : '至 ${formatDate(coupon['expires_at'])}', neutral: true)]),
      const SizedBox(height: 16), SizedBox(width: double.infinity, child: FilledButton.tonal(onPressed: available ? () => _issue(coupon) : null, child: const Text('发放优惠券'))),
    ])))); }), if (!loading && coupons.isEmpty) const EmptyPanel(icon: Icons.confirmation_number_outlined, text: '暂无优惠券'),
  ])));
}

class GroupbuyPage extends StatefulWidget {
  const GroupbuyPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<GroupbuyPage> createState() => _GroupbuyPageState();
}

class _GroupbuyPageState extends State<GroupbuyPage> {
  List<Map<String, dynamic>> campaigns = [];
  List<Map<String, dynamic>> products = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await Future.wait([widget.session.api.list('/api/groupbuy/admin/campaigns'), widget.session.api.list('/api/products/admin/raw')]); if (mounted) setState(() { campaigns = data[0]; products = data[1]; }); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  Map<String, dynamic> _product(dynamic id) => products.firstWhere((e) => intValue(e['id']) == intValue(id), orElse: () => {});

  Future<void> _edit([Map<String, dynamic>? campaign]) async {
    int? productId = intValue(campaign?['product_id']) ?? intValue(products.firstOrNull?['id']);
    int? skuId = intValue(campaign?['sku_id']);
    final title = TextEditingController(text: '${campaign?['title'] ?? ''}');
    final price = TextEditingController(text: campaign == null ? '' : '${campaign['group_price'] ?? ''}');
    final target = TextEditingController(text: '${campaign?['target_count'] ?? 2}');
    final minimum = TextEditingController(text: '${campaign?['min_quantity'] ?? 1}');
    var minutes = intValue(campaign?['time_limit_minutes']) ?? 1440;
    var active = campaign?['is_active'] != false;
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) { final product = _product(productId); final skus = listMap(product['skus']); if (!skus.any((e) => intValue(e['id']) == skuId)) skuId = null; return AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(campaign == null ? '新建拼团活动' : '编辑拼团活动'),
      content: SingleChildScrollView(child: SizedBox(width: 540, child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<int>(value: productId, isExpanded: true, decoration: const InputDecoration(labelText: '商品 *'), items: products.map((e) => DropdownMenuItem(value: intValue(e['id']), child: Text('${e['name']}', overflow: TextOverflow.ellipsis))).toList(), onChanged: campaign != null ? null : (value) => setDialogState(() { productId = value; skuId = null; })), const SizedBox(height: 12),
        DropdownButtonFormField<int?>(value: skuId, isExpanded: true, decoration: const InputDecoration(labelText: '规格'), items: [const DropdownMenuItem<int?>(value: null, child: Text('整个商品')), ...skus.map((e) => DropdownMenuItem<int?>(value: intValue(e['id']), child: Text('${e['name']}')))], onChanged: (value) => setDialogState(() => skuId = value)), const SizedBox(height: 12),
        TextField(controller: title, decoration: const InputDecoration(labelText: '套餐标题', hintText: '例如：3kg 装小龙虾')), const SizedBox(height: 12),
        ResponsiveFieldPair(first: TextField(controller: price, keyboardType: const TextInputType.numberWithOptions(decimal: true), textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '拼团价', prefixText: 'S\$ ')), second: TextField(controller: target, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '成团人数'))), const SizedBox(height: 12),
        TextField(controller: minimum, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '每人最低数量')), const SizedBox(height: 12),
        DropdownButtonFormField<int>(value: minutes, decoration: const InputDecoration(labelText: '成团时限'), items: const [DropdownMenuItem(value: 1, child: Text('1 分钟 · 测试')), DropdownMenuItem(value: 60, child: Text('1 小时')), DropdownMenuItem(value: 360, child: Text('6 小时')), DropdownMenuItem(value: 720, child: Text('12 小时')), DropdownMenuItem(value: 1440, child: Text('24 小时')), DropdownMenuItem(value: 4320, child: Text('3 天'))], onChanged: (value) => setDialogState(() => minutes = value ?? 1440)),
        if (campaign != null) SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('启用活动'), value: active, onChanged: (value) => setDialogState(() => active = value)),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: () { final groupPrice = double.tryParse(price.text); final people = int.tryParse(target.text); final minQty = int.tryParse(minimum.text); if (productId == null || groupPrice == null || groupPrice <= 0 || people == null || people < 2 || minQty == null || minQty < 1) return; Navigator.pop(context, {'product_id': productId, 'sku_id': skuId, 'group_price': groupPrice, 'target_count': people, 'min_quantity': minQty, 'title': title.text.trim().isEmpty ? null : title.text.trim(), 'time_limit_minutes': minutes, 'is_active': active}); }, child: const Text('保存'))],
    ); }));
    title.dispose(); price.dispose(); target.dispose(); minimum.dispose(); if (body == null) return;
    try { final id = intValue(campaign?['id']); if (id == null) { final createBody = {...body}..remove('is_active'); await widget.session.api.request('POST', '/api/groupbuy/admin/campaigns', body: createBody); } else { final patchBody = {...body}..remove('product_id'); await widget.session.api.request('PATCH', '/api/groupbuy/admin/campaigns/$id', body: patchBody); } await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }
  Future<void> _toggle(Map<String, dynamic> campaign) async { try { await widget.session.api.request('PATCH', '/api/groupbuy/admin/campaigns/${campaign['id']}/toggle'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  Future<void> _delete(Map<String, dynamic> campaign) async { if (!await confirmAdminAction(context, title: '删除拼团活动', message: '进行中的团可能会一并解散。确认删除吗？', confirmText: '删除', danger: true)) return; try { await widget.session.api.request('DELETE', '/api/groupbuy/admin/campaigns/${campaign['id']}'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  String _duration(dynamic raw) { final value = intValue(raw) ?? 0; if (value != 0 && value % 1440 == 0) return '${value ~/ 1440} 天'; if (value != 0 && value % 60 == 0) return '${value ~/ 60} 小时'; return '$value 分钟'; }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('拼团管理'), actions: [IconButton(onPressed: products.isEmpty ? null : () => _edit(), icon: const Icon(Icons.add_rounded))]), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), children: [
    const Text('配置拼团商品、规格、套餐价、成团人数和有效时限。停用不会影响已经发起的团。', style: TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)), if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
    ...campaigns.map((campaign) { final product = _product(campaign['product_id']); final skus = listMap(product['skus']); final sku = skus.firstWhere((e) => intValue(e['id']) == intValue(campaign['sku_id']), orElse: () => {}); final image = listMap(product['images']).firstOrNull?['image_url'] ?? ''; return Padding(padding: const EdgeInsets.only(top: 14), child: Card(child: Padding(padding: const EdgeInsets.all(16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ProductThumb(session: widget.session, url: '$image', size: 68), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text('${product['name'] ?? '商品 #${campaign['product_id']}'}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700))), StatusPill(status: campaign['is_active'] == true ? 'normal' : 'off')]), const SizedBox(height: 6), Text('${campaign['title'] ?? (campaign['sku_id'] == null ? '整个商品' : sku['name'] ?? '规格 #${campaign['sku_id']}')}', style: const TextStyle(color: AdminPalette.muted, fontSize: 12)), const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 8, children: [Tag(text: '拼团价 ${money(campaign['group_price'])}'), Tag(text: '${campaign['target_count']} 人'), Tag(text: '每人至少 ${campaign['min_quantity']} 份', neutral: true), Tag(text: _duration(campaign['time_limit_minutes']), neutral: true)])])),
      PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') _edit(campaign); if (value == 'toggle') _toggle(campaign); if (value == 'delete') _delete(campaign); }, itemBuilder: (_) => [const PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'toggle', child: Text(campaign['is_active'] == true ? '停用' : '启用')), const PopupMenuItem(value: 'delete', child: Text('删除'))]),
    ])))); }), if (!loading && campaigns.isEmpty) const EmptyPanel(icon: Icons.groups_outlined, text: '暂无拼团活动'),
  ])));
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final notifyEmail = TextEditingController();
  bool loadingEmail = true;
  @override
  void initState() { super.initState(); _loadNotifyEmail(); }
  @override
  void dispose() { notifyEmail.dispose(); super.dispose(); }
  Future<void> _loadNotifyEmail() async { try { final data = await widget.session.api.request('GET', '/api/admin/config/notify_email'); if (data is Map) notifyEmail.text = '${data['value'] ?? ''}'; } catch (_) {} finally { if (mounted) setState(() => loadingEmail = false); } }
  Future<void> _saveNotifyEmail() async { final values = notifyEmail.text.split(RegExp(r'[,，;；\s]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList(); final invalid = values.where((e) => !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)).toList(); if (invalid.isNotEmpty) return showMessage(context, '邮箱格式不正确：${invalid.join(', ')}', error: true); try { await widget.session.api.request('PUT', '/api/admin/config/', body: {'key': 'notify_email', 'value': values.join(', ')}); if (mounted) showMessage(context, values.isEmpty ? '已关闭新订单邮件通知' : '通知邮箱已保存'); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('系统设置')), body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(18, 16, 18, 100), children: [ 
    SoftSection(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [const Text('NOTIFICATION', style: TextStyle(color: AdminPalette.primary, fontWeight: FontWeight.w700, fontSize: 11, letterSpacing: 1.4)), const SizedBox(height: 12), const Text('新订单通知邮箱', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)), const SizedBox(height: 8), const Text('支持多个邮箱，用逗号分隔；留空即关闭邮件通知。', style: TextStyle(fontSize: 13, color: AdminPalette.muted)), const SizedBox(height: 20), TextField(controller: notifyEmail, enabled: !loadingEmail, keyboardType: TextInputType.emailAddress, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: InputDecoration(hintText: loadingEmail ? '读取中…' : 'boss@example.com, sales@example.com')), const SizedBox(height: 14), FilledButton(onPressed: loadingEmail ? null : _saveNotifyEmail, child: const Text('保存通知邮箱'))])),
    const SizedBox(height: 24), OutlinedButton(onPressed: () async { await widget.session.logout(); if (mounted) Navigator.pop(context); }, style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error, minimumSize: const Size.fromHeight(50)), child: const Text('退出登录')), 
  ]));
}

class UserPricingPage extends StatefulWidget {
  const UserPricingPage({super.key, required this.session, required this.user});
  final AdminSession session;
  final Map<String, dynamic> user;
  @override
  State<UserPricingPage> createState() => _UserPricingPageState();
}

class _UserPricingPageState extends State<UserPricingPage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> products = [];
  Map<int, double> overrides = {};
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); search.addListener(() => setState(() {})); _load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await Future.wait([widget.session.api.list('/api/products/admin/raw'), widget.session.api.list('/api/products/admin/users/${widget.user['id']}/sku-prices')]); if (mounted) setState(() { products = data[0]; overrides = {for (final item in data[1]) if (intValue(item['sku_id']) != null) intValue(item['sku_id'])!: number(item['price'])}; }); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final shown = products.where((e) => q.isEmpty || '${e['name']}'.toLowerCase().contains(q)).toList();
    final wholesale = widget.user['merchant_type'] == 'wholesale';
    return Scaffold(appBar: AppBar(title: Text('专属定价 · ${widget.user['email']}')), body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 48), children: [
      Text('当前按${wholesale ? '批发' : '零售'}基准价设置。专属价只作用于该用户的具体 SKU。', style: const TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)), const SizedBox(height: 14), TextField(controller: search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: '搜索商品')),
      if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: LinearProgressIndicator(minHeight: 2)), if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
      ...shown.map((product) { final skus = listMap(product['skus']); final count = skus.where((sku) => overrides.containsKey(intValue(sku['id']))).length; final image = listMap(product['images']).firstOrNull?['image_url'] ?? ''; return Padding(padding: const EdgeInsets.only(top: 12), child: Card(child: InkWell(onTap: skus.isEmpty ? null : () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => ProductPricingDetailPage(session: widget.session, user: widget.user, product: product, overrides: overrides))); _load(); }, child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [ProductThumb(session: widget.session, url: '$image', size: 56), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${product['name']}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)), const SizedBox(height: 5), Text(skus.isEmpty ? '缺少规格' : '${skus.length} 个规格${count > 0 ? ' · 已设 $count 项专属价' : ''}', style: TextStyle(color: skus.isEmpty ? AdminPalette.error : AdminPalette.muted, fontSize: 12))])), const Icon(Icons.chevron_right_rounded, color: AdminPalette.subtle)]))))); }),
      if (!loading && shown.isEmpty) const EmptyPanel(icon: Icons.price_change_outlined, text: '没有找到商品'),
    ])));
  }
}

class ProductPricingDetailPage extends StatefulWidget {
  const ProductPricingDetailPage({super.key, required this.session, required this.user, required this.product, required this.overrides});
  final AdminSession session;
  final Map<String, dynamic> user;
  final Map<String, dynamic> product;
  final Map<int, double> overrides;
  @override
  State<ProductPricingDetailPage> createState() => _ProductPricingDetailPageState();
}

class _ProductPricingDetailPageState extends State<ProductPricingDetailPage> {
  final controllers = <int, TextEditingController>{};
  bool saving = false;
  bool get wholesale => widget.user['merchant_type'] == 'wholesale';
  double base(Map<String, dynamic> sku) => wholesale ? number(sku['wholesale_price'] ?? sku['price']) : number(sku['price']);
  @override
  void initState() { super.initState(); for (final sku in listMap(widget.product['skus'])) { final id = intValue(sku['id']); if (id != null) controllers[id] = TextEditingController(text: (widget.overrides[id] ?? base(sku)).toStringAsFixed(2)); } }
  @override
  void dispose() { for (final controller in controllers.values) { controller.dispose(); } super.dispose(); }
  Future<void> _save() async {
    setState(() => saving = true);
    var changes = 0;
    try {
      for (final sku in listMap(widget.product['skus'])) {
        final id = intValue(sku['id']); if (id == null) continue;
        final value = double.tryParse(controllers[id]?.text.trim() ?? '');
        if (value == null || value <= 0) throw ApiException('“${sku['name']}”价格不正确');
        final normal = base(sku);
        final existing = widget.overrides[id];
        if ((value - normal).abs() < .005) {
          if (existing != null) { await widget.session.api.request('DELETE', '/api/products/admin/users/${widget.user['id']}/sku-price/$id'); changes++; }
        } else if (existing == null || (existing - value).abs() >= .005) {
          await widget.session.api.request('PUT', '/api/products/admin/users/${widget.user['id']}/sku-price/$id', body: {'price': value}); changes++;
        }
      }
      if (mounted) { showMessage(context, changes == 0 ? '没有需要保存的改动' : '已保存 $changes 项专属价格'); Navigator.pop(context, changes > 0); }
    } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
    finally { if (mounted) setState(() => saving = false); }
  }
  @override
  Widget build(BuildContext context) {
    final skus = listMap(widget.product['skus']);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text('${widget.product['name']} · 定价')),
      bottomNavigationBar: KeyboardSafeActionBar(child: FilledButton(onPressed: saving ? null : _save, child: Text(saving ? '保存中…' : '统一保存'))),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 140),
        children: [
          Text('输入与基准价相同的金额，即恢复默认价格。当前用户为${wholesale ? '批发' : '零售'}商家。', style: const TextStyle(color: AdminPalette.muted, fontSize: 13, height: 1.5)),
          ...skus.map((sku) {
            final id = intValue(sku['id']);
            if (id == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SoftSection(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text('${sku['name']}', style: const TextStyle(fontWeight: FontWeight.w700))), if (widget.overrides.containsKey(id)) const Tag(text: '专属价')]),
                  const SizedBox(height: 10),
                  TextField(
                    controller: controllers[id],
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    scrollPadding: mobileFormScrollPadding(context),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    decoration: InputDecoration(
                      labelText: '当前生效价',
                      prefixText: 'S\$ ',
                      helperText: '基准价 ${money(base(sku))}',
                      suffixIcon: IconButton(onPressed: () => controllers[id]?.text = base(sku).toStringAsFixed(2), tooltip: '恢复默认', icon: const Icon(Icons.restart_alt_rounded)),
                    ),
                  ),
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class ProductReviewsPage extends StatefulWidget {
  const ProductReviewsPage({super.key, required this.session, required this.product});
  final AdminSession session;
  final Map<String, dynamic> product;
  @override
  State<ProductReviewsPage> createState() => _ProductReviewsPageState();
}

class _ProductReviewsPageState extends State<ProductReviewsPage> {
  List<Map<String, dynamic>> reviews = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { setState(() { loading = true; error = null; }); try { final data = await widget.session.api.list('/api/products/${widget.product['id']}/reviews'); if (mounted) setState(() => reviews = data); } catch (e) { if (mounted) setState(() => error = e.toString()); } finally { if (mounted) setState(() => loading = false); } }
  Future<void> _edit([Map<String, dynamic>? review]) async {
    final name = TextEditingController(text: '${review?['user_email'] ?? ''}');
    final content = TextEditingController(text: '${review?['content'] ?? ''}');
    var rating = intValue(review?['rating']) ?? 5;
    final images = (review?['images'] is List ? List<String>.from((review!['images'] as List).map((e) => '$e')) : <String>[]);
    var uploading = false;
    final body = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(review == null ? '新增评价' : '编辑评价'),
      content: SingleChildScrollView(child: SizedBox(width: 520, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: '评价人名称 *')), const SizedBox(height: 12), DropdownButtonFormField<int>(value: rating, decoration: const InputDecoration(labelText: '评分'), items: [5,4,3,2,1].map((e) => DropdownMenuItem(value: e, child: Text('$e 星'))).toList(), onChanged: (value) => setDialogState(() => rating = value ?? 5)), const SizedBox(height: 12), TextField(controller: content, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: '评价内容')), const SizedBox(height: 12),
        if (images.isNotEmpty) Wrap(spacing: 8, runSpacing: 8, children: images.indexed.map((entry) => _EditableMediaTile(child: RemoteImage(session: widget.session, raw: entry.$2), onDelete: () => setDialogState(() => images.removeAt(entry.$1)))).toList()),
        const SizedBox(height: 10), OutlinedButton.icon(onPressed: uploading || images.length >= 6 ? null : () async { final files = await pickUploadAssets(extensions: const ['jpg','jpeg','png','webp']); if (files.isEmpty) return; if (images.length + files.length > 6) return; setDialogState(() => uploading = true); try { for (final file in files) { final result = await widget.session.api.upload('/api/products/${widget.product['id']}/reviews/upload-image', file); if (result is Map && result['image_url'] != null) images.add('${result['image_url']}'); } } finally { setDialogState(() => uploading = false); } }, icon: uploading ? const SizedBox.square(dimension: 15, child: CircularProgressIndicator(strokeWidth: 1.5)) : const Icon(Icons.add_photo_alternate_outlined), label: Text('添加图片 · ${images.length}/6')),
      ]))),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')), FilledButton(onPressed: uploading ? null : () { if (name.text.trim().isEmpty) return; Navigator.pop(context, {'user_email': name.text.trim(), 'rating': rating, 'content': content.text.trim(), 'images': images}); }, child: const Text('保存'))],
    )));
    name.dispose(); content.dispose(); if (body == null) return;
    try { final id = intValue(review?['id']); await widget.session.api.request(id == null ? 'POST' : 'PUT', id == null ? '/api/products/${widget.product['id']}/reviews/admin' : '/api/products/${widget.product['id']}/reviews/$id', body: body); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }
  Future<void> _delete(Map<String, dynamic> review) async { if (!await confirmAdminAction(context, title: '删除评价', message: '确定删除这条评价吗？', confirmText: '删除', danger: true)) return; try { await widget.session.api.request('DELETE', '/api/products/${widget.product['id']}/reviews/${review['id']}'); await _load(); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); } }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('评价管理 · ${widget.product['name']}'), actions: [IconButton(onPressed: () => _edit(), icon: const Icon(Icons.add_rounded))]),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        children: [
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 16), child: ErrorPanel(message: error!, retry: _load)),
          ...reviews.map((review) {
            final images = review['images'] is List ? review['images'] as List : const [];
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text('${review['user_email'] ?? '匿名用户'}', style: const TextStyle(fontWeight: FontWeight.w700))),
                      Tag(text: '${review['rating'] ?? 0} 星'),
                      PopupMenuButton<String>(onSelected: (value) { if (value == 'edit') _edit(review); if (value == 'delete') _delete(review); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('编辑')), PopupMenuItem(value: 'delete', child: Text('删除'))]),
                    ]),
                    if ('${review['content'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${review['content']}', style: const TextStyle(fontSize: 13.5, height: 1.5))),
                    if (images.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: SizedBox(height: 66, child: ListView(scrollDirection: Axis.horizontal, children: images.map((url) => Padding(padding: const EdgeInsets.only(right: 8), child: ProductThumb(session: widget.session, url: '$url', size: 66))).toList()))),
                    const SizedBox(height: 10),
                    Text(formatDate(review['created_at']), style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5)),
                  ]),
                ),
              ),
            );
          }),
          if (!loading && reviews.isEmpty) const EmptyPanel(icon: Icons.reviews_outlined, text: '暂无评价'),
        ],
      ),
    ),
  );
}

// 补充了 MoreItem 类定义
class MoreItem {
  MoreItem(this.title, this.subtitle, this.icon, this.page);
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget Function() page;
}
