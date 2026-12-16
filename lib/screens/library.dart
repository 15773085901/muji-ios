import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';
import 'detail.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  final _scroll = ScrollController();
  final List<Moment> _list = [];
  String _type = 'all';
  String _gender = '';
  String _sort = 'random';
  int _page = 1;
  bool _loading = false;
  bool _end = false;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _load();
    });
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || (!reset && _end)) return;
    setState(() => _loading = true);
    try {
      final d = await Api.moments(
          page: reset ? 1 : _page, type: _type, gender: _gender, sort: _sort, seed: DateTime.now().millisecond);
      setState(() {
        if (reset) {
          _list.clear();
          _page = 1;
          _end = false;
        }
        _list.addAll(d);
        _page += 1;
        if (d.length < 20) _end = true;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCategories() async {
    final cats = await Api.categories();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .8,
        maxChildSize: .92,
        builder: (ctx, ctrl) => Column(children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('木子素材库', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: ListView.builder(
              controller: ctrl,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cats.length,
              itemBuilder: (_, i) {
                final c = cats[i];
                if (c.children.isEmpty) return const SizedBox.shrink();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 10),
                    child: Text(c.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: c.children
                        .map((k) => GestureDetector(
                              onTap: () {
                                Navigator.pop(ctx);
                                Navigator.of(context).push(MaterialPageRoute(
                                    builder: (_) => ResultPage(keyword: k.name)));
                              },
                              child: Container(
                                width: (MediaQuery.of(context).size.width - 32 - 30) / 4,
                                height: 50,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: kBg, borderRadius: BorderRadius.circular(12)),
                                child: Text(k.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, color: kText)),
                              ),
                            ))
                        .toList(),
                  ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }

  void _openSearch() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const ResultPage(keyword: '')));

  Widget _chip(String label, bool active, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: active ? Colors.white : kBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: active ? kRed : Colors.transparent, width: 1.4),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 14,
                  color: active ? kRed : const Color(0xFF555555),
                  fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(children: [
              GestureDetector(
                onTap: _openCategories,
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.grid_view, size: 20, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _openSearch,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(22)),
                    alignment: Alignment.centerLeft,
                    child: const Row(children: [
                      Icon(Icons.search, size: 18, color: Color(0xFFBFBFBF)),
                      SizedBox(width: 6),
                      Text('搜索素材', style: TextStyle(color: Color(0xFFBFBFBF), fontSize: 15)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _chip('🔥 全部', _type == 'all', () { setState(() => _type = 'all'); _load(reset: true); }),
                const SizedBox(width: 8),
                _chip('▷ 视频', _type == 'video', () { setState(() => _type = 'video'); _load(reset: true); }),
                const SizedBox(width: 8),
                _chip('◻ 图片', _type == 'image', () { setState(() => _type = 'image'); _load(reset: true); }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Row(children: [
              for (final s in [('random', '☆ 随机'), ('hot', '🔥 热门'), ('new', '🕐 最新'), ('download', '⬇ 最多下载')])
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: GestureDetector(
                    onTap: () { setState(() => _sort = s.$1); _load(reset: true); },
                    child: Text(s.$2,
                        style: TextStyle(
                            fontSize: 13,
                            color: _sort == s.$1 ? kRed : const Color(0xFF666666),
                            fontWeight: _sort == s.$1 ? FontWeight.w600 : FontWeight.normal)),
                  ),
                ),
              const Spacer(),
              Text('${_list.length} 个素材', style: const TextStyle(fontSize: 12, color: kSub)),
            ]),
          ),
          Expanded(
            child: GridView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .62),
              itemCount: _list.length,
              itemBuilder: (_, i) => MomentCard(
                m: _list[i],
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => DetailPage(moment: _list[i]))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 分类/搜索结果页
class ResultPage extends StatefulWidget {
  final String keyword;
  const ResultPage({super.key, required this.keyword});
  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<Moment> _list = [];
  String _type = 'all';
  int _page = 1;
  bool _loading = false;
  bool _end = false;

  @override
  void initState() {
    super.initState();
    _ctrl.text = widget.keyword;
    _scroll.addListener(_onScroll);
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loading || _end || !_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading || (!reset && _end)) return;
    setState(() => _loading = true);
    try {
      final d = await Api.moments(
          page: reset ? 1 : _page, type: _type, q: _ctrl.text.trim(), sort: 'new');
      setState(() {
        if (reset) { _list.clear(); _page = 1; _end = false; }
        _list.addAll(d);
        _page += 1;
        if (d.isEmpty) _end = true;
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const chips = [('all', '🔥 全部'), ('video', '▷ 视频'), ('image', '◻ 图片'), ('live_photo', '◉ Live')];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 6),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
              Expanded(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(22)),
                  child: TextField(
                    controller: _ctrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _load(reset: true),
                    decoration: const InputDecoration(
                        hintText: '搜索素材', border: InputBorder.none, isDense: true,
                        hintStyle: TextStyle(color: Color(0xFFBFBFBF))),
                  ),
                ),
              ),
            ]),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: chips.map((c) {
                final active = _type == c.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () { setState(() => _type = c.$1); _load(reset: true); },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                      decoration: BoxDecoration(
                          color: active ? kRedSoft : Colors.white,
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(color: active ? kRed : const Color(0xFFEEEEEE))),
                      child: Text(c.$2,
                          style: TextStyle(
                              fontSize: 14.5,
                              color: active ? kRed : const Color(0xFF555555),
                              fontWeight: active ? FontWeight.w600 : FontWeight.normal)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _list.isEmpty
                ? const Center(child: Text('没有找到相关内容', style: TextStyle(color: Color(0xFFBBBBBB))))
                : GridView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .62),
                    itemCount: _list.length + (_end ? 0 : 1),
                    itemBuilder: (_, i) {
                      if (i >= _list.length) {
                        return const Center(
                            child: SizedBox(width: 22, height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: kRed)));
                      }
                      return MomentCard(
                          m: _list[i],
                          onTap: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => DetailPage(moment: _list[i]))));
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
