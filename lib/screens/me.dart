import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../api.dart';
import '../theme.dart';
import 'login.dart';
import 'settings.dart';
import 'ai.dart';

class MePage extends StatefulWidget {
  const MePage({super.key});
  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  List<Map<String, dynamic>> _menuItems = const [
    {'key': 'fav', 'name': '我的收藏', 'type': 'favorites'},
    {'key': 'dl', 'name': '下载记录', 'type': 'downloads'},
    {'key': 'credits', 'name': '次数包', 'type': 'credits'},
    {'key': 'settings', 'name': '设置', 'type': 'settings'},
  ];

  @override
  void initState() {
    super.initState();
    _loadMenu();
    if (Api.token != null) { Api.me().catchError((_) {}); }
  }

  Future<void> _loadMenu() async {
    try {
      final items = await Api.menu();
      if (mounted && items.isNotEmpty) setState(() => _menuItems = items);
    } catch (_) {}
  }

  Future<void> _openMenu(Map<String, dynamic> item) async {
    final type = (item['type'] ?? 'tips').toString();
    switch (type) {
      case 'favorites':
        _openList(context, true);
        break;
      case 'downloads':
        _openList(context, false);
        break;
      case 'credits':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VipPage()));
        break;
      case 'settings':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsPage()));
        break;
      case 'url':
        final url = (item['url'] ?? '').toString().trim();
        if (url.isEmpty) return;
        final uri = Uri.tryParse(url.contains('://') ? url : 'https://$url');
        if (uri != null) {
          final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (!ok && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('无法打开链接：$url')));
          }
        }
        break;
      default:
        final text = (item['text'] ?? '').toString();
        showDialog(context: context, builder: (_) => AlertDialog(
          title: Text((item['name'] ?? '').toString()),
          content: Text(text.isEmpty ? '暂无内容' : text),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('知道了'))],
        ));
    }
  }

  Map<String, dynamic>? get _u => Api.user;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: authTick,
      builder: (context, _, __) {
        final u = _u;
        return SafeArea(
      child: u == null
          ? Column(children: [
              const Padding(
                padding: EdgeInsets.only(top: 18),
                child: Text('我的', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              const Icon(Icons.person_outline, size: 72, color: Color(0xFFB9B9B9)),
              const SizedBox(height: 12),
              const Text('未登录', style: TextStyle(color: Color(0xFFB0B0B0), fontSize: 16)),
              const SizedBox(height: 18),
              SizedBox(
                width: 200,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const LoginPage())),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: kRed, shape: StadiumBorder()),
                  child: const Text('去登录', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
              const Spacer(flex: 2),
            ])
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Center(
                    child: Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: Text('我的', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))),
                Row(children: [
                  CircleAvatar(
                      radius: 28,
                      backgroundColor: kRedSoft,
                      child: const Icon(Icons.person, color: kRed, size: 30)),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(u['nickname']?.toString() ?? '用户',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(u['phone']?.toString() ?? '', style: const TextStyle(color: kSub, fontSize: 12)),
                  ]),
                  const Spacer(),
                  TextButton(
                      onPressed: () async {
                        await Api.logout();
                        setState(() {});
                      },
                      child: const Text('退出', style: TextStyle(color: kSub))),
                ]),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const VipPage())),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                            colors: [Color(0xFF2B1A1F), Color(0xFF4A1F28)])),
                    child: Builder(builder: (_) {
                      final mem = u?['membership'];
                      final expire = (mem is Map) ? (mem['expireAt']?.toString() ?? '') : '';
                      final expDate = expire.isNotEmpty ? DateTime.tryParse(expire) : null;
                      final isVip = expDate != null && expDate.isAfter(DateTime.now());
                      final planName = (mem is Map ? (mem['name']?.toString() ?? '') : '');
                      return Row(children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(isVip ? (planName.isNotEmpty ? planName : '会员已开通') : '开通会员',
                              style: const TextStyle(color: Color(0xFFFFE7C2), fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(isVip ? '有效期至 ${expire.substring(0, 10)}' : '无限下载 · 全部素材',
                              style: TextStyle(color: Colors.white.withOpacity(.7), fontSize: 12)),
                        ]),
                        const Spacer(),
                        Text(isVip ? '续费 ›' : '去开通 ›',
                            style: const TextStyle(color: Color(0xFFFFC46B), fontSize: 13)),
                      ]);
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                _cell('AI 展示面', () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiPage()))),
              ..._menuItems.map((m) => _cell((m['name'] ?? '').toString(), () => _openMenu(m))),
              ],
            ),
        );
      },
    );
  }

  Widget _cell(String title, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFF4F4F4)))),
          child: Row(children: [
            Text(title, style: const TextStyle(fontSize: 15)),
            const Spacer(),
            const Icon(Icons.chevron_right, size: 18, color: Color(0xFFBBBBBB)),
          ]),
        ),
      );

  Future<void> _openList(BuildContext context, bool fav) async {
    if (Api.token == null) return;
    try {
      final list = fav ? await Api.favorites() : await Api.downloads();
      if (!context.mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => Scaffold(
                appBar: AppBar(title: Text(fav ? '我的收藏' : '下载记录')),
                body: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(list[i].text, maxLines: 2, overflow: TextOverflow.ellipsis),
                    subtitle: Text(list[i].time),
                  ),
                ),
              )));
    } catch (_) {}
  }
}

class VipPage extends StatefulWidget {
  const VipPage({super.key});
  @override
  State<VipPage> createState() => _VipPageState();
}

class _VipPageState extends State<VipPage> {
  final _code = TextEditingController();
  List<Map<String, dynamic>> _plans = [];
  String _status = '';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final p = await Api.plans();
      setState(() => _plans = p);
    } catch (_) {}
  }

  Future<void> _openUrl(dynamic raw) async {
    final u = (raw ?? '').toString().trim();
    if (u.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('购买链接暂未配置')));
      }
      return;
    }
    final uri = Uri.tryParse(u);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('无法打开购买链接')));
    }
  }

  Future<void> _redeem() async {
    try {
      final d = await Api.redeem(_code.text.trim());
      await Api.me();                       // 拉最新会员状态
      setState(() => _status = '兑换成功：${d['plan']}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('兑换成功：${d['plan']}')));
        Navigator.of(context).pop();        // 回到「我的」，会员卡立即刷新
      }
    } catch (e) {
      setState(() => _status = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(Api.vipTitle)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Expanded(child: TextField(controller: _code, decoration: pillInput('输入卡密，如 XYQ-XXXX-XXXX-XXXX'))),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: _redeem,
            style: ElevatedButton.styleFrom(backgroundColor: kRed, minimumSize: const Size(0, 50)),
            child: const Text('兑换', style: TextStyle(color: Colors.white)),
          ),
        ]),
        if (_status.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 10), child: Text(_status, style: const TextStyle(color: kSub))),
        const SizedBox(height: 16),
        ..._plans.map((p) => GestureDetector(
              onTap: () => _openUrl(p['url']),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 12)]),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((p['name'] ?? '').toString(),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text((p['desc'] ?? '').toString(), style: const TextStyle(color: kSub, fontSize: 12)),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('¥${p['price']}',
                        style: const TextStyle(color: kRed, fontSize: 20, fontWeight: FontWeight.w800)),
                    if ((p['url'] ?? '').toString().trim().isNotEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text('点击购买 ›', style: TextStyle(color: kSub, fontSize: 11)),
                      ),
                  ]),
                ]),
              ),
            )),
        if (Api.aiPacks.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('AI 展示面点数', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...Api.aiPacks.map((p) => GestureDetector(
                onTap: () => _openUrl(p['url']),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF0E6D8)),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(.04), blurRadius: 10)]),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text((p['name'] ?? 'AI 点数').toString(),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if ((p['points'] ?? '').toString().trim().isNotEmpty) '${p['points']} 点',
                            (p['desc'] ?? '').toString(),
                          ].where((x) => x.trim().isNotEmpty).join(' · '),
                          style: const TextStyle(color: kSub, fontSize: 12),
                        ),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('¥${p['price']}',
                          style: const TextStyle(color: kRed, fontSize: 20, fontWeight: FontWeight.w800)),
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Text('点击购买 ›', style: TextStyle(color: kSub, fontSize: 11)),
                      ),
                    ]),
                  ]),
                ),
              )),
        ],
      ]),
    );
  }
}
