import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api.dart';
import 'ai.dart';
import '../theme.dart';
import 'me.dart';

/// 会员门禁：非会员显示付费墙
class MemberGate extends StatelessWidget {
  final Widget child;
  const MemberGate({super.key, required this.child});

  bool get _isMember {
    final u = Api.user;
    if (u == null) return false;
    final m = u['membership'];
    if (m is! Map) return false;
    final exp = DateTime.tryParse(m['expireAt']?.toString() ?? '');
    return exp != null && exp.isAfter(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: authTick,
      builder: (context, _, __) {
        if (_isMember) return child;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 56, color: Color(0xFFCCCCCC)),
            const SizedBox(height: 16),
            const Text('该栏目仅会员可见',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kText)),
            const SizedBox(height: 8),
            const Text('开通会员后可浏览素材库 / 找灵感 / 朋友圈',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: kSub)),
            const SizedBox(height: 22),
            SizedBox(
              width: 180,
              height: 46,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const VipPage())),
                style: ElevatedButton.styleFrom(
                    backgroundColor: kRed, shape: StadiumBorder()),
                child: const Text('去开通', style: TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
        );
      },
    );
  }
}

/// 资源包列表（公众号文章样式）
class ResourceListPage extends StatefulWidget {
  const ResourceListPage({super.key});
  @override
  State<ResourceListPage> createState() => _ResourceListPageState();
}

class _ResourceListPageState extends State<ResourceListPage> {
  List<Map<String, dynamic>> _list = [];
  final _search = TextEditingController();
  String _q = '';
  int _left = -1;
  bool _loading = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filtered {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return _list;
    return _list.where((r) {
      final t = ((r['title'] ?? '').toString() + ' ' + (r['desc'] ?? '').toString()).toLowerCase();
      return t.contains(q);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.resources();
      setState(() => _list = d);
      if (Api.token != null) {
        final q = await Api.quota();
        setState(() => _left = q['left'] as int? ?? 0);
      }
    } catch (_) {}
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                itemCount: _filtered.length + 1,
                separatorBuilder: (_, __) => const Divider(height: 26, color: Color(0xFFF2F2F2)),
                itemBuilder: (_, i) {
                  if (i == 0) return _header();
                  return _articleCard(_filtered[i - 1]);
                },
              ),
            ),
    );
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 6),
        child: Column(children: [
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const AiPage())),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF2B1A1F), Color(0xFF4A1F28)]),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: const [
                Icon(Icons.auto_awesome, color: Color(0xFFF2D08D)),
                SizedBox(width: 10),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('AI 展示面',
                      style: TextStyle(
                          color: Color(0xFFF2D08D), fontSize: 15, fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text('上传照片 → 诊断 → 试穿 → 生成',
                      style: TextStyle(color: Color(0xFFE0D6C4), fontSize: 12)),
                ])),
                Icon(Icons.chevron_right, color: Color(0xFFE0D6C4)),
              ]),
            ),
          ),
          Row(children: [
            const Text('资源合集',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kText)),
            const Spacer(),
            Text(_left >= 0 ? '剩余获取次数：$_left' : '登录后可获取',
                style: const TextStyle(fontSize: 12, color: kSub)),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _q = v),
            decoration: InputDecoration(
              hintText: '搜索资源',
              prefixIcon: const Icon(Icons.search, size: 20, color: kSub),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              filled: true,
              fillColor: const Color(0xFFF5F5F7),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ]),
      );

  Widget _articleCard(Map<String, dynamic> r) {
    return GestureDetector(
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => ResourceDetailPage(id: r['id'].toString()))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r['title']?.toString() ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, height: 1.4, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(r['desc']?.toString() ?? '',
                    style: const TextStyle(fontSize: 12.5, color: kSub)),
                const SizedBox(height: 8),
                Row(children: [
                  Text(r['createdAt']?.toString() ?? '',
                      style: const TextStyle(fontSize: 11.5, color: Color(0xFFBBBBBB))),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                        color: kRedSoft, borderRadius: BorderRadius.circular(4)),
                    child: const Text('资源包',
                        style: TextStyle(fontSize: 10.5, color: kRed, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ]),
            ),
            const SizedBox(width: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 92, height: 92,
                child: (r['cover']?.toString().isNotEmpty ?? false)
                    ? CachedNetworkImage(cacheKey: Api.cacheKeyOf(r['cover'].toString()), imageUrl: r['cover'].toString(), fit: BoxFit.cover)
                    : Container(color: const Color(0xFFF2F2F2)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class ResourceDetailPage extends StatefulWidget {
  final String id;
  const ResourceDetailPage({super.key, required this.id});
  @override
  State<ResourceDetailPage> createState() => _ResourceDetailPageState();
}

class _ResourceDetailPageState extends State<ResourceDetailPage> {
  Map<String, dynamic>? _r;
  int _left = -1;
  bool _loading = true;
  String? _shareUrl;
  String? _sharePwd;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _r = await Api.resource(widget.id);
      if (Api.token != null) {
        final q = await Api.quota();
        _left = q['left'] as int? ?? 0;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _get() async {
    if (!mounted) return;
    try {
      final d = await Api.getResource(widget.id);
      setState(() {
        _shareUrl = d['shareUrl']?.toString();
        _sharePwd = d['sharePwd']?.toString();
        _left = d['quotaLeft'] as int? ?? _left;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('获取成功，剩余 $_left 次')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final r = _r;
    if (r == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('资源详情')),
        body: const Center(child: Text('资源不存在')),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('资源详情')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(r['title']?.toString() ?? '',
              style: const TextStyle(fontSize: 21, height: 1.4, fontWeight: FontWeight.w800, color: kText)),
          const SizedBox(height: 10),
          Text('${r['createdAt']}　·　${r['desc']}',
              style: const TextStyle(fontSize: 12.5, color: kSub)),
          const SizedBox(height: 16),
          if ((r['cover']?.toString().isNotEmpty ?? false))
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(cacheKey: Api.cacheKeyOf(r['cover'].toString()), imageUrl: r['cover'].toString(), fit: BoxFit.cover),
            ),
          const SizedBox(height: 20),
          const Text('资源说明',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(
            '本资源共 ${r['posts']} 条内容、'
            '${r['files']} 个文件，压缩后约 ${r['sizeMB']} MB。\n'
            '获取后可在网盘转存/下载，链接有时效，请尽快保存。',
            style: const TextStyle(fontSize: 14.5, height: 1.7, color: Color(0xFF444444)),
          ),
          const SizedBox(height: 24),
          if (_shareUrl != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: const Color(0xFFF7F9FF), borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE3EBFF))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('获取链接', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SelectableText(_shareUrl!,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF2F6BFF))),
                if (_sharePwd != null && _sharePwd!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('提取码：$_sharePwd', style: const TextStyle(fontSize: 13)),
                ],
                const SizedBox(height: 6),
                Text('剩余获取次数：$_left', style: const TextStyle(fontSize: 12, color: kSub)),
              ]),
            )
          else
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _get,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kRed, shape: StadiumBorder()),
                child: Text(_left >= 0 ? '获取资源（剩余 $_left 次）' : '登录后获取',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ),
          const SizedBox(height: 10),
          const Text('每个账号可获取次数由后台设置；链接失效请联系客服。',
              style: TextStyle(fontSize: 12, color: Color(0xFFBBBBBB))),
        ],
      ),
    );
  }
}
