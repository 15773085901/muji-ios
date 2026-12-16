import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api.dart';
import '../theme.dart';
import 'detail.dart';

class MomentsPage extends StatefulWidget {
  const MomentsPage({super.key});
  @override
  State<MomentsPage> createState() => _MomentsPageState();
}

class _MomentsPageState extends State<MomentsPage> {
  final List<Moment> _list = [];
  final ScrollController _scroll = ScrollController();
  String _type = 'all';
  String _gender = '';
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  static const int _pageSize = 20;
  String _cover = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || !_hasMore || !_scroll.hasClients) return;
    // 快到底部就加载下一页
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 500) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    _loading = true;
    try {
      final d = await Api.moments(
          page: reset ? 1 : _page, size: _pageSize, type: _type, gender: _gender, sort: 'new');
      setState(() {
        if (reset) {
          _list.clear();
          _page = 1;
          _cover = d.where((e) => e.type != 'video').map((e) => e.coverUrl)
              .firstWhere((e) => e.isNotEmpty, orElse: () => '');
        }
        _list.addAll(d);
        _page += 1;
        _hasMore = d.length >= _pageSize;
      });
    } catch (_) {}
    _loading = false;
  }

  Future<void> _aiCopy(Moment m) async {
    try {
      final lines = await Api.aiCopy(m.text);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('文案灵感', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            for (final l in lines)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFFF6F8), borderRadius: BorderRadius.circular(12)),
                child: Text(l, style: const TextStyle(fontSize: 14, height: 1.5)),
              ),
          ]),
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    const tabs = [('all', '综合'), ('video', '视频'), ('image', '图片'), ('live_photo', 'Live')];
    return SafeArea(
      child: Column(children: [
        SizedBox(
          height: 200,
          child: Stack(children: [
            Positioned.fill(
              child: _cover.isEmpty
                  ? Container(color: const Color(0xFFEEEEEE))
                  : CachedNetworkImage(cacheKey: Api.cacheKeyOf(_cover), imageUrl: _cover, fit: BoxFit.cover),
            ),
            Positioned(
              right: 14,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(18)),
                child: const Text('🔍 搜索', style: TextStyle(color: Colors.white, fontSize: 14)),
              ),
            ),
            const Positioned(
                left: 14, bottom: 14,
                child: Text('📷 更换封面', style: TextStyle(color: Colors.white, fontSize: 13))),
            Positioned(
              right: 14,
              bottom: 12,
              child: CircleAvatar(
                  radius: 24,
                  backgroundColor: kRed,
                  child: Text((Api.user?['nickname'] ?? '用').toString().substring(0, 1),
                      style: const TextStyle(color: Colors.white, fontSize: 18))),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(children: [
            for (final t in tabs)
              GestureDetector(
                onTap: () { setState(() { _type = t.$1; _hasMore = true; }); _load(reset: true); },
                child: Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Column(children: [
                    Text(t.$2,
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: _type == t.$1 ? FontWeight.w700 : FontWeight.normal,
                            color: _type == t.$1 ? kText : const Color(0xFF888888))),
                    const SizedBox(height: 4),
                    Container(height: 3, width: 20,
                        color: _type == t.$1 ? kRed : Colors.transparent),
                  ]),
                ),
              ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
            itemCount: _list.length + (_hasMore ? 1 : 0),
            itemBuilder: (_, i) {
              if (i >= _list.length) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: kRed))),
                );
              }
              final m = _list[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 12)]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(color: kRedSoft, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.person, color: kRed),
                    ),
                    const SizedBox(width: 10),
                    const Text('木子素材库', style: TextStyle(color: kRed, fontSize: 16, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(m.time, style: const TextStyle(color: Color(0xFFBBBBBB), fontSize: 11)),
                  ]),
                  const SizedBox(height: 10),
                  Text(m.text, style: const TextStyle(fontSize: 15, height: 1.5)),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => _aiCopy(m),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFF3D57), Color(0xFFFF8A9B)]),
                          borderRadius: BorderRadius.circular(18)),
                      child: const Text('✦ 生成文案',
                          style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    children: (m.type == 'video' && m.coverUrl.isNotEmpty ? [m.coverUrl] : m.urls.take(4)).map((u) => GestureDetector(
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => DetailPage(moment: m))),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: CachedNetworkImage(cacheKey: Api.cacheKeyOf(u), imageUrl: Api.thumbUrl(u, 400), fit: BoxFit.cover),
                          ),
                        )).toList(),
                  ),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}
