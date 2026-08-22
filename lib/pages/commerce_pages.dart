part of '../main.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.session, required this.openMenu, required this.openAi});
  final AdminSession session;
  final VoidCallback openMenu;
  final VoidCallback openAi;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool loading = true;
  String? error;
  List<Map<String, dynamic>> orders = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await widget.session.api.list('/api/orders/admin/all');
      if (!mounted) return;
      result.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      setState(() => orders = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayOrders = orders.where((o) {
      final date = DateTime.tryParse('${o['created_at']}')?.toLocal();
      return date != null && date.year == today.year && date.month == today.month && date.day == today.day;
    }).toList();
    final pending = todayOrders.where((e) => e['status'] == 'pending').length;
    final processing = todayOrders.where((e) => e['status'] == 'processing').length;
    final shipping = todayOrders.where((e) => e['status'] == 'shipping').length;
    final completed = todayOrders.where((e) => e['status'] == 'completed').length;
    final revenue = todayOrders
        .where((e) => {'processing', 'shipping', 'completed'}.contains(e['status']))
        .fold<double>(0, (sum, e) => sum + number(e['total']));

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            pinned: true,
            leading: IconButton(onPressed: widget.openMenu, icon: const Icon(Icons.menu_rounded)),
            title: const Text('首页'),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
            sliver: SliverList.list(children: [
              const Text('TODAY · SEAOVA', style: TextStyle(color: AdminPalette.primary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
              const SizedBox(height: 10),
              const Text('今天', style: TextStyle(color: AdminPalette.ink, fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -.8)),
              const SizedBox(height: 8),
              Text('${today.month} 月 ${today.day} 日 · 实时经营数据', style: const TextStyle(color: AdminPalette.muted, fontSize: 13)),
              const SizedBox(height: 32),
              if (loading) const LinearProgressIndicator(minHeight: 2),
              if (error != null) ErrorPanel(message: error!, retry: _load),
              Row(children: [
                Expanded(child: _HomeMetric(label: '今日订单', value: '${todayOrders.length}')),
                const SizedBox(width: 16),
                Expanded(child: _HomeMetric(label: '今日营收', value: money(revenue), accent: true)),
              ]),
              const SizedBox(height: 32),
              const SectionTitle('订单状态'),
              const SizedBox(height: 14),
              SoftSection(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 24),
                child: Row(children: [
                  Expanded(child: _StatusNumber(label: '待确认', value: pending)),
                  Expanded(child: _StatusNumber(label: '处理中', value: processing)),
                  Expanded(child: _StatusNumber(label: '配送中', value: shipping)),
                  Expanded(child: _StatusNumber(label: '已完成', value: completed)),
                ]),
              ),
              const SizedBox(height: 32),
              Material(
                color: AdminPalette.primary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: widget.openAi,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Row(children: [
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('AI 助理', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                        SizedBox(height: 8),
                        Text('查订单、分析销售、搜索商品', style: TextStyle(color: Color(0xb3ffffff), fontSize: 13)),
                      ])),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
                        child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _HomeMetric extends StatelessWidget {
  const _HomeMetric({required this.label, required this.value, this.accent = false});
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AdminPalette.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AdminPalette.lineSoft, width: 1.5),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AdminPalette.muted, fontSize: 13)),
      const SizedBox(height: 16),
      Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: accent ? AdminPalette.primary : AdminPalette.ink, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -.7)),
    ]),
  );
}

class _StatusNumber extends StatelessWidget {
  const _StatusNumber({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(children: [
    Text('$value', style: const TextStyle(color: AdminPalette.ink, fontSize: 22, fontWeight: FontWeight.w700)),
    const SizedBox(height: 6),
    Text(label, style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5)),
  ]);
}

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  List<Map<String, dynamic>> orders = [];
  bool loading = true;
  String filter = '';
  String? error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final data = await widget.session.api.list('/api/orders/admin/all');
      data.sort((a, b) => '${b['created_at']}'.compareTo('${a['created_at']}'));
      if (mounted) setState(() => orders = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = filter.isEmpty ? orders : orders.where((e) => e['status'] == filter).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('订单管理')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(physics: const AlwaysScrollableScrollPhysics(), slivers: [
          SliverToBoxAdapter(child: SizedBox(height: 56, child: ListView(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8), scrollDirection: Axis.horizontal, children: [
            StatusChip(text: '全部', selected: filter.isEmpty, count: orders.length, onTap: () => setState(() => filter = '')),
            ...orderStatus.entries.map((e) => StatusChip(text: e.value, selected: filter == e.key, count: orders.where((o) => o['status'] == e.key).length, onTap: () => setState(() => filter = e.key))),
          ]))),
          if (loading) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
          if (error != null) SliverPadding(padding: const EdgeInsets.all(24), sliver: SliverToBoxAdapter(child: ErrorPanel(message: error!, retry: _load))),
          if (!loading && shown.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: EmptyPanel(icon: Icons.receipt_long_outlined, text: '该状态下暂无订单')),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 48), 
            sliver: SliverList.separated(
              itemCount: shown.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16), 
              itemBuilder: (_, i) => OrderCard(session: widget.session, order: shown[i], onTap: () async {
                final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => OrderDetailPage(session: widget.session, order: shown[i])));
                if (changed == true) _load();
              }),
            ),
          ),
        ]),
      ),
    );
  }
}

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.session, required this.order});
  final AdminSession session;
  final Map<String, dynamic> order;
  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  late String originalStatus;
  late String status;
  late String originalFee;
  String? originalDeliveryMethod;
  String? deliveryMethod;
  late final TextEditingController fee;
  late final FocusNode feeFocus;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    originalStatus = '${widget.order['status']}';
    // 安全兜底
    if (!orderStatus.containsKey(originalStatus)) {
      originalStatus = orderStatus.keys.isNotEmpty ? orderStatus.keys.first : '';
    }
    status = originalStatus;

    final rawDeliveryFee = widget.order['delivery_fee'];
    originalFee = rawDeliveryFee == null ? '' : number(rawDeliveryFee).toStringAsFixed(2);
    originalDeliveryMethod = rawDeliveryFee == null
        ? null
        : number(rawDeliveryFee) > 0 ? 'rider' : 'self';
    deliveryMethod = originalDeliveryMethod;
    fee = TextEditingController(text: originalFee);
    feeFocus = FocusNode();
  }

  // 交互做减法：判断状态或配送费是否发生改变
  bool get hasChanges => status != originalStatus ||
      (status == 'processing' &&
          (deliveryMethod != originalDeliveryMethod || fee.text.trim() != originalFee));

  @override
  void dispose() {
    fee.dispose();
    feeFocus.dispose();
    super.dispose();
  }

  void _chooseDeliveryMethod(String method) {
    FocusScope.of(context).unfocus();
    if (method == 'self') {
      fee.text = '0.00';
    } else if ((double.tryParse(fee.text.trim()) ?? 0) <= 0) {
      fee.clear();
    }
    setState(() {
      deliveryMethod = method;
    });
    if (method == 'rider') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) feeFocus.requestFocus();
      });
    }
  }

  Future<void> _save() async {
    var path = '/api/orders/${widget.order['id']}/status?status=${Uri.encodeQueryComponent(status)}';
    if (status == 'processing') {
      if (deliveryMethod == null) {
        return showMessage(context, '请先选择自己配送或呼叫骑手', error: true);
      }
      final value = deliveryMethod == 'self' ? 0.0 : double.tryParse(fee.text.trim());
      if (value == null || (deliveryMethod == 'rider' && (value <= 0 || value > 10000))) {
        feeFocus.requestFocus();
        return showMessage(context, '请输入大于 0 且不超过 S\$10,000 的骑手配送费', error: true);
      }
      FocusScope.of(context).unfocus();
      path += '&delivery_fee=${Uri.encodeQueryComponent(value.toStringAsFixed(2))}';
    }
    if (status == 'refunded' && !await confirmAdminAction(context, title: '确认退款状态', message: '系统会退还该单使用的积分并扣回已发消费积分；PayNow 实付款仍需你线下退款。确定继续吗？', confirmText: '已确认退款')) return;
    if (status == 'cancelled' && !await confirmAdminAction(context, title: '确认取消订单', message: '取消订单不会退还已使用积分。需要退积分时应选择“已退款”。确定继续吗？')) return;
    if (status == 'completed' && originalStatus != 'completed' && !await confirmAdminAction(context, title: '手动完成订单', message: '该订单会立即计入营业额和毛利，并按规则发放消费积分。确定继续吗？')) return;
    setState(() => busy = true);
    try {
      await widget.session.api.request('PATCH', path);
      if (mounted) {
        showMessage(context, '订单状态已更新');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _deleteOrder() async {
    if (!await confirmAdminAction(context, title: '删除订单', message: '只应用于清理错误数据；不会自动退款，且操作不可恢复。', confirmText: '删除订单', danger: true)) return;
    setState(() => busy = true);
    try { await widget.session.api.request('DELETE', '/api/orders/${widget.order['id']}'); if (mounted) { showMessage(context, '订单已删除'); Navigator.pop(context, true); } }
    catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final items = listMap(o['items']);
    final postal = '${o['postal'] ?? ''}'.trim();
    
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('订单详情'),
        actions: [
          IconButton(
            onPressed: busy ? null : _deleteOrder,
            tooltip: '删除错误订单',
            icon: const Icon(Icons.delete_outline_rounded),
          ),
          const SizedBox(width: 10),
        ],
      ),
      // 手机键盘弹起时操作区跟随 viewInsets 上移，输入框和确定按钮始终可见。
      bottomNavigationBar: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).padding.bottom + 14),
          decoration: const BoxDecoration(
            color: AdminPalette.surface,
            border: Border(top: BorderSide(color: AdminPalette.lineSoft, width: 1)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: '当前订单状态', isDense: true),
                items: orderStatus.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                onChanged: busy ? null : (v) => setState(() => status = v!),
              ),
              if (status == 'processing') ...[
                const SizedBox(height: 12),
                const Text('配送方式', style: TextStyle(fontSize: 12, color: AdminPalette.muted, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _DeliveryMethodChoice(
                    selected: deliveryMethod == 'self',
                    icon: Icons.store_mall_directory_outlined,
                    title: '自己配送',
                    subtitle: '配送费 S\$0',
                    onTap: busy ? null : () => _chooseDeliveryMethod('self'),
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _DeliveryMethodChoice(
                    selected: deliveryMethod == 'rider',
                    icon: Icons.delivery_dining_outlined,
                    title: '呼叫骑手',
                    subtitle: '填写骑手配送费',
                    onTap: busy ? null : () => _chooseDeliveryMethod('rider'),
                  )),
                ]),
                if (deliveryMethod == 'rider') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: fee,
                    focusNode: feeFocus,
                    enabled: !busy,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    decoration: InputDecoration(
                      labelText: '骑手配送费',
                      hintText: '例如 8.00',
                      prefixText: 'S\$ ',
                      isDense: true,
                      suffixIcon: TextButton(
                        onPressed: () => FocusScope.of(context).unfocus(),
                        child: const Text('完成'),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: busy || !hasChanges ? null : _save,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(busy ? '更新中…' : hasChanges ? '确定更新' : '状态尚未修改'),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40), 
        children: [
          Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Expanded(child: Text('${o['order_no'] ?? '-'}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))), StatusPill(status: '${o['status']}')]),
            const SizedBox(height: 20),
            KeyValue(label: '收货码', value: '${o['pay_code'] ?? '—'}', strong: true),
            KeyValue(label: '下单时间', value: formatDate(o['created_at'])),
            KeyValue(label: '付款方式', value: o['payment_method'] == 'cod' ? '货到付款' : '全款'),
            KeyValue(label: '订单总额', value: money(o['total']), strong: true),
          ]))),
          const SizedBox(height: 24),
          const SectionTitle('收货信息'),
          const SizedBox(height: 12),
          Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${o['receiver'] ?? '未填写姓名'} · +65 ${o['phone'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 8),
            Text('${o['address'] ?? '-'}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14, height: 1.5)),
            const SizedBox(height: 6),
            Text('邮编：${postal.isEmpty ? '—' : postal}', style: const TextStyle(color: AdminPalette.muted, fontSize: 13)),
            if ('${o['delivery_note'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text('备注：${o['delivery_note']}', style: const TextStyle(fontSize: 13))),
          ]))),
          const SizedBox(height: 24),
          const SectionTitle('商品明细'),
          const SizedBox(height: 12),
          SoftSection(padding: const EdgeInsets.all(16), child: Column(children: items.indexed.map((entry) {
            final i = entry.$1;
            final item = entry.$2;
            return Column(children: [
              Padding(padding: const EdgeInsets.all(8), child: Row(children: [
                ProductThumb(session: widget.session, url: '${item['product_img'] ?? ''}', size: 56),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${item['product_name'] ?? '-'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 6),
                  Text('${money(item['price'])} × ${item['quantity'] ?? 0}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Text('${item['pickup_site_is_snapshot'] == false ? '来源站点（当前配置）' : '来源站点'}：${item['pickup_site_name'] ?? '未分配'}', style: const TextStyle(color: AdminPalette.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                  if ('${item['pickup_site_address'] ?? ''}'.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text('${item['pickup_site_address']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AdminPalette.muted, fontSize: 11.5, height: 1.35)),
                    ),
                ])),
                Text(money(number(item['price']) * number(item['quantity'])), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ])),
              if (i < items.length - 1) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
            ]);
          }).toList())),
        ]
      ),
    );
  }
}

class _DeliveryMethodChoice extends StatelessWidget {
  const _DeliveryMethodChoice({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AdminPalette.primary.withOpacity(.08) : AdminPalette.canvas,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
      side: BorderSide(color: selected ? AdminPalette.primary : AdminPalette.line),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(children: [
          Icon(icon, size: 20, color: selected ? AdminPalette.primary : AdminPalette.muted),
          const SizedBox(width: 9),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: selected ? AdminPalette.primary : AdminPalette.ink)),
            const SizedBox(height: 2),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, color: AdminPalette.muted)),
          ])),
          if (selected) const Icon(Icons.check_circle_rounded, size: 18, color: AdminPalette.primary),
        ]),
      ),
    ),
  );
}

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key, required this.session});
  final AdminSession session;
  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> products = [];
  bool loading = true;
  String type = '';
  String? error;

  @override
  void initState() { super.initState(); search.addListener(() => setState(() {})); _load(); }
  @override
  void dispose() { search.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() { loading = true; error = null; });
    try {
      final data = await widget.session.api.list('/api/products/admin/raw');
      if (mounted) setState(() => products = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _toggle(Map<String, dynamic> p) async {
    final next = p['status'] == 'on' ? 'off' : 'on';
    try {
      await widget.session.api.request('PUT', '/api/products/${p['id']}', body: productPayload(p, status: next));
      setState(() => p['status'] = next);
      showMessage(context, next == 'on' ? '商品已上架' : '商品已下架');
    } catch (e) {
      showMessage(context, e.toString(), error: true);
    }
  }

  Future<void> _delete(Map<String, dynamic> product) async {
    if (!await confirmAdminAction(context, title: '删除商品', message: '确定删除“${product['name']}”吗？商品、规格和相关素材将无法恢复。', confirmText: '删除', danger: true)) return;
    try {
      await widget.session.api.request('DELETE', '/api/products/${product['id']}');
      if (mounted) showMessage(context, '商品已删除');
      await _load();
    } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final shown = products.where((p) => (q.isEmpty || '${p['name']}'.toLowerCase().contains(q)) && (type.isEmpty || '${p['product_type'] ?? 'live'}' == type)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('商品管理')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () async { final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProductEditorPage(session: widget.session))); if (changed == true) _load(); }, label: const Text('发布商品')),
      body: RefreshIndicator(onRefresh: _load, child: CustomScrollView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, physics: const AlwaysScrollableScrollPhysics(), slivers: [
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 16), child: TextField(controller: search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: '搜索商品名称')))),
        SliverToBoxAdapter(child: SizedBox(height: 52, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4), children: [
          StatusChip(text: '全部', selected: type.isEmpty, onTap: () => setState(() => type = '')),
          ...productTypes.entries.map((e) => StatusChip(text: e.value, selected: type == e.key, onTap: () => setState(() => type = e.key))),
        ]))),
        if (loading) const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
        if (error != null) SliverPadding(padding: const EdgeInsets.all(24), sliver: SliverToBoxAdapter(child: ErrorPanel(message: error!, retry: _load))),
        if (!loading && shown.isEmpty) const SliverFillRemaining(hasScrollBody: false, child: EmptyPanel(icon: Icons.inventory_2_outlined, text: '没有找到商品')),
        SliverPadding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 96), sliver: SliverList.separated(
          itemCount: shown.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16), 
          itemBuilder: (_, i) {
            final p = shown[i];
            final skus = listMap(p['skus']);
            final minPrice = skus.isEmpty ? number(p['price']) : skus.map((e) => number(e['price'])).reduce((a, b) => a < b ? a : b);
            final stock = skus.fold<double>(0, (sum, e) => sum + number(e['stock']));
            final image = listMap(p['images']).firstOrNull?['image_url']?.toString() ?? '';
            return Card(child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () async { final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProductEditorPage(session: widget.session, product: p))); if (changed == true) _load(); }, child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
              ProductThumb(session: widget.session, url: image, size: 72),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['name'] ?? '-'}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [Tag(text: productTypes['${p['product_type'] ?? 'live'}'] ?? '鲜活'), Tag(text: '库存 ${stock.toInt()}', neutral: true)]),
                const SizedBox(height: 10),
                Text('${money(minPrice)} 起', style: const TextStyle(color: AdminPalette.primary, fontWeight: FontWeight.w800, fontSize: 15)),
              ])),
              Column(children: [Switch(value: p['status'] == 'on', onChanged: (_) => _toggle(p)), PopupMenuButton<String>(tooltip: '更多操作', onSelected: (value) { if (value == 'edit') Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ProductEditorPage(session: widget.session, product: p))).then((changed) { if (changed == true) _load(); }); if (value == 'reviews') Navigator.push(context, MaterialPageRoute(builder: (_) => ProductReviewsPage(session: widget.session, product: p))); if (value == 'delete') _delete(p); }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('编辑商品')), PopupMenuItem(value: 'reviews', child: Text('评价管理')), PopupMenuItem(value: 'delete', child: Text('删除商品'))])]),
            ]))));
          },
        )),
      ])),
    );
  }
}

class ProductEditorPage extends StatefulWidget {
  const ProductEditorPage({super.key, required this.session, this.product});
  final AdminSession session;
  final Map<String, dynamic>? product;
  @override
  State<ProductEditorPage> createState() => _ProductEditorPageState();
}

class _ProductEditorPageState extends State<ProductEditorPage> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: '${widget.product?['name'] ?? ''}');
  late final origin = TextEditingController(text: '${widget.product?['origin'] ?? ''}');
  late final description = TextEditingController(text: '${widget.product?['description'] ?? ''}');
  late final sales = TextEditingController(text: '${widget.product?['sales'] ?? 0}');
  
  late String productType;
  late String status;
  
  late List<Map<String, dynamic>> skus = listMap(widget.product?['skus']).isEmpty
      ? [{'name': '', 'price': '', 'wholesale_price': '', 'original_price': '', 'stock': 0}]
      : listMap(widget.product?['skus']).map((e) => {...e}).toList();
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> sites = [];
  int? categoryId;
  int? siteId;
  bool loading = true;
  bool busy = false;
  late List<Map<String, dynamic>> images = listMap(widget.product?['images']).map((e) => {...e}).toList();
  late Map<String, dynamic>? video = listMap(widget.product?['videos']).firstOrNull ?? (widget.product?['video'] is Map ? Map<String, dynamic>.from(widget.product!['video']) : null);
  final pendingImages = <UploadAsset>[];
  UploadAsset? pendingVideo;
  
  bool _hasChanges = false; // 记录内容是否有更改

  @override
  void initState() { 
    super.initState(); 
    
    // 如果是新建商品，默认展示保存按钮；如果是编辑，默认隐藏
    _hasChanges = widget.product == null; 
    
    // 给输入框绑定监听，只要改变了就标记为脏数据
    name.addListener(_markChanged);
    origin.addListener(_markChanged);
    description.addListener(_markChanged);
    sales.addListener(_markChanged);
    
    productType = '${widget.product?['product_type'] ?? 'live'}';
    status = '${widget.product?['status'] ?? 'on'}';
    
    // 安全兜底
    if (!productTypes.containsKey(productType)) {
      productType = productTypes.keys.isNotEmpty ? productTypes.keys.first : 'live';
    }
    if (status != 'on' && status != 'off') status = 'off';

    categoryId = intValue(widget.product?['category_id']); 
    siteId = intValue(widget.product?['site_id']); 
    _loadOptions(); 
  }

  void _markChanged() {
    if (!_hasChanges) setState(() => _hasChanges = true);
  }

  @override
  void dispose() {
    name.dispose(); origin.dispose(); description.dispose(); sales.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final remaining = 10 - images.length - pendingImages.length;
    if (remaining <= 0) return showMessage(context, '每个商品最多 10 张图片', error: true);
    final files = await pickUploadAssets(extensions: const ['jpg', 'jpeg', 'png', 'webp']);
    if (files.isEmpty) return;
    if (files.length > remaining) return showMessage(context, '最多还能添加 $remaining 张图片', error: true);
    setState(() { pendingImages.addAll(files); _hasChanges = true; });
  }

  Future<void> _pickVideo() async {
    final files = await pickUploadAssets(extensions: const ['mp4', 'mov', 'webm'], multiple: false);
    if (files.isEmpty) return;
    setState(() { pendingVideo = files.first; _hasChanges = true; });
  }

  Future<void> _removeImage(Map<String, dynamic> image) async {
    final id = intValue(image['id']);
    if (id == null || !await confirmAdminAction(context, title: '删除商品图片', message: '确定删除这张图片吗？', confirmText: '删除', danger: true)) return;
    try { await widget.session.api.request('DELETE', '/api/products/images/$id'); if (mounted) setState(() => images.removeWhere((e) => intValue(e['id']) == id)); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _removeVideo() async {
    final id = intValue(video?['id']);
    if (id == null || !await confirmAdminAction(context, title: '删除商品视频', message: '确定删除当前视频吗？', confirmText: '删除', danger: true)) return;
    try { await widget.session.api.request('DELETE', '/api/products/videos/$id'); if (mounted) setState(() => video = null); } catch (e) { if (mounted) showMessage(context, e.toString(), error: true); }
  }

  Future<void> _loadOptions() async {
    try {
      final data = await Future.wait([widget.session.api.list('/api/categories/admin/tree'), widget.session.api.list('/api/pickup-sites/admin')]);
      
      // 保留当前已选，防止因为下架被过滤导致崩溃
      categories = data[0].expand((e) => listMap(e['children'])).where((e) => e['is_active'] != false || intValue(e['id']) == categoryId).toList();
      sites = data[1].where((e) => e['is_active'] != false || intValue(e['id']) == siteId).toList();
      
      // 不在列表中强制置空
      if (!categories.any((e) => intValue(e['id']) == categoryId)) categoryId = null;
      if (!sites.any((e) => intValue(e['id']) == siteId)) siteId = null;

      categoryId ??= intValue(categories.firstOrNull?['id']);
      siteId ??= intValue(sites.firstOrNull?['id']);
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    if (categoryId == null || siteId == null) return showMessage(context, '请选择分类和提货站点', error: true);
    final normalizedSkus = <Map<String, dynamic>>[];
    for (final sku in skus) {
      final n = '${sku['name']}'.trim();
      final price = number(sku['price']);
      final wholesale = number(sku['wholesale_price']);
      final original = number(sku['original_price']);
      if (n.isEmpty || price <= 0 || wholesale <= 0 || original <= 0) return showMessage(context, '请完整填写每个规格及三种价格', error: true);
      normalizedSkus.add({'name': n, 'price': price, 'wholesale_price': wholesale, 'original_price': original, 'stock': number(sku['stock']).toInt(), 'sort_order': normalizedSkus.length});
    }
    final selectedCategory = categories.firstWhere((e) => intValue(e['id']) == categoryId, orElse: () => {});
    Map<String, dynamic> parent = {};
    try {
      final tree = await widget.session.api.list('/api/categories/admin/tree');
      parent = tree.firstWhere((p) => listMap(p['children']).any((c) => intValue(c['id']) == categoryId), orElse: () => {});
    } catch (_) {}
    final payload = {
      'name': name.text.trim(), 'origin': origin.text.trim(), 'unit': normalizedSkus.first['name'],
      'category_id': categoryId, 'cat': parent['name'] ?? widget.product?['cat'] ?? '', 'sub_cat': selectedCategory['name'] ?? widget.product?['sub_cat'] ?? '',
      'site_id': siteId, 'product_type': productType, 'description': description.text.trim(), 'status': status,
      'sales': int.tryParse(sales.text) ?? 0, 'stock': true,
      'price': normalizedSkus.map((e) => number(e['price'])).reduce((a, b) => a < b ? a : b),
      'wholesale_price': normalizedSkus.map((e) => number(e['wholesale_price'])).reduce((a, b) => a < b ? a : b),
      'original_price': normalizedSkus.map((e) => number(e['original_price'])).reduce((a, b) => a < b ? a : b),
      if (widget.product == null) 'skus': normalizedSkus,
    };
    setState(() => busy = true);
    try {
      dynamic savedProduct;
      if (widget.product == null) {
        savedProduct = await widget.session.api.request('POST', '/api/products/', body: payload);
      } else {
        final productId = widget.product!['id'];
        final oldIds = listMap(widget.product!['skus']).map((e) => intValue(e['id'])).whereType<int>().toSet();
        final keptIds = <int>{};
        for (final sku in normalizedSkus) {
          final index = normalizedSkus.indexOf(sku);
          final originalSku = index < skus.length ? skus[index] : <String, dynamic>{};
          final id = intValue(originalSku['id']);
          if (id == null) {
            await widget.session.api.request('POST', '/api/products/$productId/skus', body: sku);
          } else {
            keptIds.add(id);
            await widget.session.api.request('PUT', '/api/products/$productId/skus/$id', body: sku);
          }
        }
        for (final id in oldIds.difference(keptIds)) {
          await widget.session.api.request('DELETE', '/api/products/$productId/skus/$id');
        }
        await widget.session.api.request('PUT', '/api/products/$productId', body: payload);
        savedProduct = widget.product;
      }
      final productId = intValue(savedProduct is Map ? savedProduct['id'] : widget.product?['id']);
      if (productId == null) throw const ApiException('商品保存成功，但返回中没有商品 ID，素材尚未上传');
      for (final image in pendingImages) { await widget.session.api.upload('/api/products/$productId/images', image); }
      if (pendingVideo != null) { await widget.session.api.upload('/api/products/$productId/video', pendingVideo!); }
      if (mounted) { showMessage(context, widget.product == null ? '商品已发布' : '商品已保存'); Navigator.pop(context, true); }
    } catch (e) {
      if (mounted) showMessage(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: Text(widget.product == null ? '发布商品' : '编辑商品')),
      // 内容改变后显示保存按钮；键盘弹起时操作栏始终停在键盘上方。
      bottomNavigationBar: _hasChanges || keyboardVisible
          ? KeyboardSafeActionBar(child: FilledButton(onPressed: busy || loading || !_hasChanges ? null : _save, child: Text(busy ? '保存中…' : _hasChanges ? '保存商品' : '暂无修改')))
          : const SizedBox.shrink(),
      body: loading ? const Center(child: CircularProgressIndicator()) : Form(key: formKey, child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 140),
        children: [
        const SectionTitle('基本信息'), const SizedBox(height: 14),
        SoftSection(child: Column(children: [
          TextFormField(controller: name, textInputAction: TextInputAction.next, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(labelText: '商品名称'), validator: requiredText),
          const SizedBox(height: 16),
          ResponsiveFieldPair(
            first: DropdownButtonFormField<int>(value: categoryId, isExpanded: true, decoration: const InputDecoration(labelText: '二级分类'), items: categories.map((e) => DropdownMenuItem(value: intValue(e['id']), child: Text('${e['name']}', overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) { setState(() => categoryId = v); _markChanged(); }),
            second: DropdownButtonFormField<int>(value: siteId, isExpanded: true, decoration: const InputDecoration(labelText: '提货站点'), items: sites.map((e) => DropdownMenuItem(value: intValue(e['id']), child: Text('${e['name']}', overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) { setState(() => siteId = v); _markChanged(); }),
          ),
          const SizedBox(height: 16),
          ResponsiveFieldPair(
            first: DropdownButtonFormField<String>(value: productType, isExpanded: true, decoration: const InputDecoration(labelText: '储存类型'), items: productTypes.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(), onChanged: (v) { setState(() => productType = v!); _markChanged(); }),
            second: DropdownButtonFormField<String>(value: status, isExpanded: true, decoration: const InputDecoration(labelText: '状态'), items: const [DropdownMenuItem(value: 'on', child: Text('上架')), DropdownMenuItem(value: 'off', child: Text('下架'))], onChanged: (v) { setState(() => status = v!); _markChanged(); }),
          ),
          const SizedBox(height: 16),
          TextFormField(controller: origin, textInputAction: TextInputAction.next, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(labelText: '产地'), validator: requiredText),
          const SizedBox(height: 16),
          TextField(controller: description, minLines: 4, maxLines: 8, textInputAction: TextInputAction.newline, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(labelText: '商品描述')),
          const SizedBox(height: 16),
          TextField(controller: sales, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, scrollPadding: mobileFormScrollPadding(context), onSubmitted: (_) => FocusScope.of(context).unfocus(), decoration: const InputDecoration(labelText: '销量')),
        ])),
        const SizedBox(height: 30),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const SectionTitle('商品图片'), Text('16:9 · ${images.length + pendingImages.length} / 10', style: const TextStyle(color: AdminPalette.muted, fontSize: 12))]),
        const SizedBox(height: 12),
        SoftSection(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (images.isEmpty && pendingImages.isEmpty) const Text('暂无图片。商品列表和订单中的缩略图会显示为“无图”。', style: TextStyle(color: AdminPalette.muted, fontSize: 12.5)),
          if (images.isNotEmpty || pendingImages.isNotEmpty) Wrap(spacing: 10, runSpacing: 10, children: [
            ...images.map((image) => _EditableMediaTile(
              child: RemoteImage(session: widget.session, raw: image['image_url']),
              onDelete: () => _removeImage(image),
            )),
            ...pendingImages.indexed.map((entry) => _EditableMediaTile(child: Image.memory(entry.$2.bytes, fit: BoxFit.cover), badge: '待上传', onDelete: () => setState(() => pendingImages.removeAt(entry.$1)))),
          ]),
          const SizedBox(height: 12), OutlinedButton.icon(onPressed: images.length + pendingImages.length >= 10 ? null : _pickImages, icon: const Icon(Icons.add_photo_alternate_outlined), label: const Text('选择商品图片')),
        ])),
        const SizedBox(height: 26),
        const SectionTitle('商品视频'), const SizedBox(height: 12),
        SoftSection(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (video != null) Row(children: [const Icon(Icons.movie_outlined, color: AdminPalette.muted), const SizedBox(width: 10), Expanded(child: Text('${video?['video_url'] ?? '已上传视频'}', maxLines: 1, overflow: TextOverflow.ellipsis)), TextButton(onPressed: _removeVideo, child: const Text('删除'))]),
          if (pendingVideo != null) Row(children: [const Icon(Icons.upload_file_outlined), const SizedBox(width: 10), Expanded(child: Text(pendingVideo!.name, maxLines: 1, overflow: TextOverflow.ellipsis)), TextButton(onPressed: () => setState(() => pendingVideo = null), child: const Text('移除'))]),
          if (video == null && pendingVideo == null) const Text('暂无视频', style: TextStyle(color: AdminPalette.muted, fontSize: 12.5)),
          const SizedBox(height: 12), OutlinedButton.icon(onPressed: _pickVideo, icon: const Icon(Icons.video_call_outlined), label: Text(video == null && pendingVideo == null ? '选择商品视频' : '替换视频')),
        ])),
        const SizedBox(height: 32),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const SectionTitle('商品规格'), TextButton(onPressed: () { setState(() => skus.add({'name': '', 'price': '', 'wholesale_price': '', 'original_price': '', 'stock': 0})); _markChanged(); }, child: const Text('添加规格'))]),
        ...skus.indexed.map((entry) => Padding(padding: const EdgeInsets.only(top: 14), child: SkuEditor(index: entry.$1, sku: entry.$2, canDelete: skus.length > 1, onDelete: () { setState(() => skus.removeAt(entry.$1)); _markChanged(); }, onUpdate: _markChanged))),
      ])),
    );
  }
}

class _EditableMediaTile extends StatelessWidget {
  const _EditableMediaTile({required this.child, required this.onDelete, this.badge});
  final Widget child;
  final VoidCallback onDelete;
  final String? badge;
  @override
  Widget build(BuildContext context) => Stack(children: [
    ClipRRect(borderRadius: BorderRadius.circular(7), child: SizedBox(width: 150, child: AspectRatio(aspectRatio: 16 / 9, child: ColoredBox(color: AdminPalette.lineSoft, child: child)))),
    Positioned(right: 4, top: 4, child: Material(color: Colors.black.withOpacity(.62), shape: const CircleBorder(), child: InkWell(customBorder: const CircleBorder(), onTap: onDelete, child: const Padding(padding: EdgeInsets.all(5), child: Icon(Icons.close_rounded, color: Colors.white, size: 13))))),
    if (badge != null) Positioned(left: 4, bottom: 4, child: Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), color: Colors.black.withOpacity(.65), child: Text(badge!, style: const TextStyle(color: Colors.white, fontSize: 9)))),
  ]);
}

class SkuEditor extends StatelessWidget {
  const SkuEditor({super.key, required this.index, required this.sku, required this.canDelete, required this.onDelete, required this.onUpdate});
  final int index;
  final Map<String, dynamic> sku;
  final bool canDelete;
  final VoidCallback onDelete;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 430 ? 16 : 20), child: Column(children: [
    Row(children: [Expanded(child: Text('规格 ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15))), if (canDelete) IconButton(onPressed: onDelete, visualDensity: VisualDensity.compact, icon: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error))]),
    const SizedBox(height: 8),
    TextFormField(initialValue: '${sku['name'] ?? ''}', textInputAction: TextInputAction.next, scrollPadding: mobileFormScrollPadding(context), decoration: const InputDecoration(labelText: '规格名，例如 500g'), onChanged: (v) { sku['name'] = v; onUpdate(); }, validator: requiredText),
    const SizedBox(height: 14),
    ResponsiveFieldPair(first: NumberField(label: '零售价', value: sku['price'], onChanged: (v) { sku['price'] = v; onUpdate(); }), second: NumberField(label: '批发价', value: sku['wholesale_price'], onChanged: (v) { sku['wholesale_price'] = v; onUpdate(); })),
    const SizedBox(height: 14),
    ResponsiveFieldPair(first: NumberField(label: '原价成本', value: sku['original_price'], onChanged: (v) { sku['original_price'] = v; onUpdate(); }), second: NumberField(label: '库存', value: sku['stock'], decimal: false, onChanged: (v) { sku['stock'] = v; onUpdate(); })),
  ])));
}

class NumberField extends StatelessWidget {
  const NumberField({super.key, required this.label, required this.value, required this.onChanged, this.decimal = true});
  final String label;
  final dynamic value;
  final ValueChanged<String> onChanged;
  final bool decimal;
  @override
  Widget build(BuildContext context) => TextFormField(
    initialValue: '$value',
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    textInputAction: TextInputAction.done,
    scrollPadding: mobileFormScrollPadding(context),
    onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
    decoration: InputDecoration(labelText: label, prefixText: label == '库存' ? null : 'S\$ '),
    onChanged: onChanged,
  );
}
