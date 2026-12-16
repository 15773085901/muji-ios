import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../api.dart';
import '../theme.dart';
import 'detail.dart';

class InspirePage extends StatefulWidget {
  const InspirePage({super.key});
  @override
  State<InspirePage> createState() => _InspirePageState();
}

class _InspirePageState extends State<InspirePage> {
  final _pc = PageController();
  final List<Moment> _list = [];
  String _type = 'all';
  int _page = 1;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final d = await Api.moments(page: _page, size: 20, type: _type, sort: 'random', seed: DateTime.now().millisecond);
      setState(() {
        _list.addAll(d);
        _page += 1;
      });
    } catch (_) {}
    _loading = false;
  }

  @override
  Widget build(BuildContext context) {
    const tabs = [('all', '推荐'), ('live_photo', 'Live'), ('video', '视频'), ('image', '图文')];
    return Container(
      color: Colors.black,
      child: SafeArea(
        child: Stack(children: [
          PageView.builder(
            controller: _pc,
            scrollDirection: Axis.vertical,
            itemCount: _list.length,
            onPageChanged: (i) {
              if (i > _list.length - 4) _load();
            },
            itemBuilder: (_, i) => _InspireItem(m: _list[i]),
          ),
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.16), borderRadius: BorderRadius.circular(22)),
                child: Row(children: [
                  for (final t in tabs)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _type = t.$1;
                          _list.clear();
                          _page = 1;
                        });
                        _load();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(t.$2,
                            style: TextStyle(
                                fontSize: 15,
                                color: _type == t.$1 ? Colors.white : Colors.white70,
                                fontWeight: _type == t.$1 ? FontWeight.w700 : FontWeight.normal)),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _InspireItem extends StatefulWidget {
  final Moment m;
  const _InspireItem({required this.m});
  @override
  State<_InspireItem> createState() => _InspireItemState();
}

class _InspireItemState extends State<_InspireItem> with WidgetsBindingObserver {
  VideoPlayerController? _vc;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    final v = widget.m.videoUrl;
    WidgetsBinding.instance.addObserver(this);
    if (v != null) {
      final c = VideoPlayerController.networkUrl(Uri.parse(v));
      _vc = c;
      c.initialize().then((_) {
        if (!mounted) return;
        c.setLooping(true);
        setState(() {});
      }).catchError((_) {});
    }
  }

  Future<void> _toggle() async {
    final c = _vc;
    if (c == null || !c.value.isInitialized) return;
    if (_playing) {
      await c.pause();
    } else {
      await c.play();
    }
    if (mounted) setState(() => _playing = !_playing);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _vc?.pause();
      if (mounted && _playing) setState(() => _playing = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    return Stack(fit: StackFit.expand, children: [
      GestureDetector(
        onTap: _toggle,
        child: Stack(fit: StackFit.expand, children: [
          if (_vc != null && _vc!.value.isInitialized && _playing)
            FittedBox(fit: BoxFit.cover, child: SizedBox(
                width: _vc!.value.size.width, height: _vc!.value.size.height,
                child: VideoPlayer(_vc!)))
          else
            CachedNetworkImage(cacheKey: Api.cacheKeyOf(m.coverUrl), imageUrl: Api.thumbUrl(m.coverUrl, 720), fit: BoxFit.cover),
          if (m.type == 'video' && !_playing)
            const Center(child: Icon(Icons.play_circle_outline, color: Colors.white, size: 64)),
        ]),
      ),
      Positioned(
        right: 12,
        bottom: 140,
        child: Column(children: [
          _action(Icons.star_border, '${m.fav}'),
          const SizedBox(height: 20),
          _action(Icons.download, '${m.dl}'),
          const SizedBox(height: 20),
          _action(Icons.block, '不喜欢'),
        ]),
      ),
      Positioned(
        left: 16,
        right: 80,
        bottom: 70,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('木子素材库', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(m.text, maxLines: 3, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.45)),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => InfoPage(moment: m))),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(16)),
              child: const Text('查看详情 ›', style: TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ),
        ]),
      ),
    ]);
  }

  Widget _action(IconData icon, String label) => Column(children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
      ]);
}
