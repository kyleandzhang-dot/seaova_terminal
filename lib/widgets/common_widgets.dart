part of '../main.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.icon, required this.tint});
  final String label;
  final String value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20), // 增加内边距
    decoration: BoxDecoration(
      color: AdminPalette.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AdminPalette.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tint.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 17, color: tint),
            ),
            const Spacer(),
            Text(
              label,
              style: const TextStyle(color: AdminPalette.muted, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AdminPalette.ink, fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -.5),
        ),
      ],
    ),
  );
}

class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.icon, required this.title, required this.value, required this.color, required this.onTap});
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AdminPalette.surface,
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Ink(
        decoration: BoxDecoration(
          border: Border.all(color: AdminPalette.line),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: color.withOpacity(.10), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5))),
          Text(value, style: const TextStyle(color: AdminPalette.ink, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(width: 6),
          const Icon(Icons.chevron_right_rounded, size: 18, color: AdminPalette.subtle),
        ]),
      ),
      ),
    ),
  );
}

class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.session, required this.order, required this.onTap});
  final AdminSession session;
  final Map<String, dynamic> order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final items = listMap(order['items']);
    final first = items.firstOrNull ?? {};
    final postal = '${order['postal'] ?? ''}'.trim();
    return Material(
      color: AdminPalette.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(20), // 核心：大幅增加四周留白
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AdminPalette.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '订单号 ${order['order_no'] ?? '-'}', 
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AdminPalette.ink, letterSpacing: 0.5)
                    ),
                  ),
                  StatusPill(status: '${order['status']}'),
                ],
              ),
              const SizedBox(height: 18), 
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductThumb(session: session, url: '${first['product_img'] ?? ''}', size: 58),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${first['product_name'] ?? '暂无商品明细'}', 
                          maxLines: 2, 
                          overflow: TextOverflow.ellipsis, 
                          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.4)
                        ),
                        if (items.length > 1) 
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('等共 ${items.length} 件商品', style: const TextStyle(fontSize: 12, color: AdminPalette.muted)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    money(order['total']), 
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AdminPalette.primary)
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Divider(height: 1, color: AdminPalette.lineSoft),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined, size: 14, color: AdminPalette.subtle),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${order['receiver'] ?? '未填写'}  ·  邮编 ${postal.isEmpty ? '—' : postal}\n${order['address'] ?? '-'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AdminPalette.muted, height: 1.45),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(formatDate(order['created_at']), style: const TextStyle(fontSize: 11.5, color: AdminPalette.subtle)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MiniOrderCard extends StatelessWidget {
  const MiniOrderCard({super.key, required this.order});
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AdminPalette.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AdminPalette.line),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${order['order_no'] ?? '-'}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('${order['receiver'] ?? '未填写收货人'}  ·  ${formatDate(order['created_at'])}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AdminPalette.subtle)),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Text(money(order['total']), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AdminPalette.primary)),
      ],
    ),
  );
}

class ProductThumb extends StatelessWidget {
  const ProductThumb({super.key, required this.session, required this.url, required this.size, this.radius = 8});
  final AdminSession session;
  final String url;
  final double size;
  final double radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Container(
      width: size * 1.5,
      height: size, 
      color: AdminPalette.lineSoft, 
      child: url.trim().isEmpty
        ? const Center(child: Text('无图', style: TextStyle(color: AdminPalette.subtle, fontSize: 11))) 
        : RemoteImage(session: session, raw: url)
    )
  );
}

class RemoteImage extends StatelessWidget {
  const RemoteImage({super.key, required this.session, required this.raw, this.fit = BoxFit.cover});
  final AdminSession session;
  final dynamic raw;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = resolveMediaUrl(widgetBase: session.apiBase, raw: raw);
    if (url.isEmpty) {
      return const ColoredBox(
        color: AdminPalette.lineSoft,
        child: Center(child: Icon(Icons.image_outlined, color: AdminPalette.subtle, size: 20)),
      );
    }
    return Image.network(
      url,
      fit: fit,
      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: AdminPalette.lineSoft,
        child: Center(child: Icon(Icons.broken_image_outlined, color: AdminPalette.subtle, size: 20)),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.text, required this.selected, required this.onTap, this.count});
  final String text; final bool selected; final VoidCallback onTap; final int? count;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8), 
    child: ChoiceChip(
      selected: selected, 
      onSelected: (_) => onTap(), 
      label: Text(count == null ? text : '$text $count')
    )
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color text;
    String label = adminStatusLabels[status] ?? orderStatus[status] ?? status;

    switch (status) {
      case 'completed': 
      case 'paid':
      case 'normal':
        bg = const Color(0xFF171717);      // 纯黑底色
        border = const Color(0xFF171717);
        text = Colors.white;              // 反白文字
        break;
      case 'pending': 
        bg = const Color(0xFFFFFFFF);     // 白底
        border = const Color(0xFFA3A3A3); // 中度灰边框
        text = const Color(0xFF525252);
        break;
      case 'banned':
      case 'rejected':
      case 'refunded':
        bg = const Color(0xfffef2f2);
        border = const Color(0xfffecaca);
        text = AdminPalette.error;
        break;
      default:
        bg = const Color(0xFFF5F5F5);     // 浅灰底
        border = const Color(0xFFE5E5E5); // 浅灰边框
        text = const Color(0xFF737373);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border, width: 1), // 加入 1px 细边框
        borderRadius: BorderRadius.circular(4),      // 更小的锐利圆角
      ),
      child: Text(
        label,
        style: TextStyle(color: text, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.2),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag({super.key, required this.text, this.neutral = false});
  final String text;
  final bool neutral;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: neutral ? AdminPalette.lineSoft : AdminPalette.canvas,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: AdminPalette.line, width: 0.5),
    ),
    child: Text(
      text,
      style: TextStyle(color: neutral ? AdminPalette.muted : AdminPalette.inkSoft, fontSize: 11, fontWeight: FontWeight.w500),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key}); final String text;
  @override
  Widget build(BuildContext context) => Row(children: [
    Container(width: 4, height: 16, decoration: BoxDecoration(color: AdminPalette.primary, borderRadius: BorderRadius.circular(2))),
    const SizedBox(width: 10),
    Text(text, style: const TextStyle(color: AdminPalette.ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.2)),
  ]);
}

class KeyValue extends StatelessWidget {
  const KeyValue({super.key, required this.label, required this.value, this.strong = false});
  final String label; final String value; final bool strong;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10), 
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start, 
      children: [
        SizedBox(width: 88, child: Text(label, style: const TextStyle(color: AdminPalette.muted, fontSize: 13))), 
        Expanded(child: Text(value, textAlign: TextAlign.right, style: TextStyle(color: strong ? AdminPalette.primary : AdminPalette.ink, fontWeight: strong ? FontWeight.w700 : FontWeight.w500, fontSize: strong ? 15 : 14)))
      ]
    )
  );
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel({super.key, required this.message, required this.retry});
  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    decoration: BoxDecoration(color: const Color(0xfffef2f2), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xfffecaca))),
    child: Row(
      children: [
        Expanded(child: Text(message, style: const TextStyle(color: AdminPalette.error, fontSize: 13, height: 1.5))),
        const SizedBox(width: 12),
        TextButton(onPressed: retry, child: const Text('重新加载', style: TextStyle(color: AdminPalette.error, fontWeight: FontWeight.w600))),
      ],
    ),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 80),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 64, height: 64, 
          decoration: BoxDecoration(color: AdminPalette.surface, border: Border.all(color: AdminPalette.line, width: 1.5), borderRadius: BorderRadius.circular(18)), 
          child: Icon(icon, color: AdminPalette.subtle, size: 28)
        ),
        const SizedBox(height: 18),
        Text(text, style: const TextStyle(color: AdminPalette.muted, fontSize: 14)),
      ]),
    ),
  );
}

class SoftSection extends StatelessWidget {
  const SoftSection({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.color = AdminPalette.surface});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: color, 
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AdminPalette.line),
    ),
    child: child,
  );
}

class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AdminPalette.surface,
      border: Border(top: BorderSide(color: AdminPalette.line)),
    ),
    child: SafeArea(
      minimum: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: child,
    ),
  );
}

const orderStatus = {'pending': '待确认', 'processing': '处理中', 'shipping': '配送中', 'completed': '已完成', 'cancelled': '已取消', 'refunded': '已退款'};
const adminStatusLabels = {'normal': '启用', 'off': '停用', 'paid': '已通过', 'rejected': '已驳回', 'banned': '已封禁'};
const productTypes = {'live': '鲜活', 'chilled': '冷藏', 'frozen': '冷冻', 'ambient': '常温'};
const fieldLabel = {'address': '地址', 'phone': '电话', 'sort_order': '排序', 'link_url': '链接', 'min_spend': '门槛', 'discount_amount': '优惠', 'issued_count': '已发', 'used_count': '已用', 'sku_name': '规格', 'group_price': '拼团价', 'target_count': '人数'};

List<Map<String, dynamic>> listMap(dynamic value) => value is List ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
double number(dynamic value) => value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
int? intValue(dynamic value) => value is int ? value : int.tryParse('$value');
String money(dynamic value) => 'S\$${number(value).toStringAsFixed(2)}';
String? requiredText(String? value) => value == null || value.trim().isEmpty ? '此项必填' : null;
String initials(String value) => value.trim().isEmpty ? '?' : value.trim().substring(0, 1).toUpperCase();
String firstUseful(Map<String, dynamic> value, List<String> fields) { for (final f in fields) { final v = value[f]; if (v != null && '$v'.trim().isNotEmpty) return '$v'; } return '#${value['id'] ?? '-'}'; }
String formatDate(dynamic value) { final date = DateTime.tryParse('$value')?.toLocal(); if (date == null) return '—'; String two(int v) => v.toString().padLeft(2, '0'); return '${date.year}-${two(date.month)}-${two(date.day)} ${two(date.hour)}:${two(date.minute)}'; }
String resolveMediaUrl({required String widgetBase, required dynamic raw}) {
  final value = '${raw ?? ''}'.trim().replaceAll('\\', '/');
  if (value.isEmpty) return '';
  final base = Uri.tryParse(widgetBase.replaceFirst(RegExp(r'/+$'), ''));
  if (base == null || !base.hasScheme) return value;
  if (value.startsWith('//')) return '${base.scheme}:$value';
  final uri = Uri.tryParse(value);
  if (uri != null && uri.hasScheme) {
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2', '0.0.0.0'};
    if (localHosts.contains(uri.host)) {
      return base.replace(path: uri.path, query: uri.hasQuery ? uri.query : null, fragment: uri.hasFragment ? uri.fragment : null).toString();
    }
    if (base.scheme == 'https' && uri.scheme == 'http' && uri.host == base.host) {
      return uri.replace(scheme: 'https').toString();
    }
    return uri.toString();
  }
  return base.resolve(value.startsWith('/') ? value : '/$value').toString();
}

Future<List<UploadAsset>> pickUploadAssets({required List<String> extensions, bool multiple = true}) async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: extensions,
    allowMultiple: multiple,
    withData: true,
  );
  if (result == null) return const [];
  return result.files
      .where((file) => file.bytes != null)
      .map((file) => UploadAsset(name: file.name, bytes: file.bytes!))
      .toList();
}
Map<String, dynamic> productPayload(Map<String, dynamic> p, {required String status}) => {
  'name': p['name'], 'origin': p['origin'] ?? '', 'unit': p['unit'] ?? (listMap(p['skus']).firstOrNull?['name'] ?? '件'),
  'category_id': p['category_id'], 'cat': p['cat'] ?? '', 'sub_cat': p['sub_cat'] ?? '', 'site_id': p['site_id'],
  'product_type': p['product_type'] ?? 'live', 'description': p['description'] ?? '', 'status': status, 'sales': p['sales'] ?? 0,
  'stock': true, 'price': p['price'] ?? 0, 'wholesale_price': p['wholesale_price'] ?? p['price'] ?? 0, 'original_price': p['original_price'] ?? p['price'] ?? 0,
};

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text), backgroundColor: error ? Theme.of(context).colorScheme.error : null, behavior: SnackBarBehavior.floating));
}

extension FirstOrNull<T> on List<T> { T? get firstOrNull => isEmpty ? null : first; }
