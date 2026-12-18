import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import '../api.dart';
import '../downloader.dart';
import '../theme.dart';


Future<void> doDownload(BuildContext context, Moment m) async {
  if (Api.token == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先登录后下载')));
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('开始下载…'), duration: Duration(seconds: 60)));
  try {
    final r = await Downloader.saveMoment(m, onProgress: (done, total) {
      if (total > 1) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(SnackBar(content: Text('正在下载 $done/$total …'), duration: const Duration(minutes: 5)));
      }
    });
    messenger.hideCurrentSnackBar();
    if (r.ok > 0) {
      messenger.showSnackBar(SnackBar(content: Text('已保存 ${r.ok}/${r.total} 个文件到相册')));
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(r.error.isEmpty ? '下载失败，请重试' : '下载失败：${r.error}'),
        duration: const Duration(seconds: 5)));
    }
  } catch (e) {
    messenger.hideCurrentSnackBar();
    final msg = e.toString();
    messenger.showSnackBar(SnackBar(
      content: Text(msg.contains('402') || msg.contains('仅会员') ? '开通会员后可下载' : '下载失败：$msg'),
      duration: const Duration(seconds: 5)));
  }
}

/// 大图浏览（左右滑）
class DetailPage extends StatefulWidget {
  final Moment moment;
  const DetailPage({super.key, required this.moment});
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> with WidgetsBindingObserver {
  final _pc = PageController();
  int _idx = 0;
  VideoPlayerController? _vc;
  VideoPlayerController? _liveVc;
  bool _livePlaying = false;
  List<String> _allUrls = const [];

  static final _vidRe = RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false);

  bool get _isVideoType => widget.moment.type == 'video';

  List<String> get _images =>
      _allUrls.where((u) => !_vidRe.hasMatch(u)).toList();

  List<String> get _videos =>
      _allUrls.where((u) => _vidRe.hasMatch(u)).toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _allUrls = List<String>.from(widget.moment.urls);
    if (widget.moment.type == 'live_photo') _loadFull();
    // 只有「视频」类型才自动播放；Live 图先显示静态图，点了再播
    if (_isVideoType) {
      _setup(_videos.isNotEmpty ? _videos.first : (widget.moment.urls.isEmpty ? '' : widget.moment.urls.first));
    }
  }

  Future<void> _loadFull() async {
    // 列表接口只返回前 9 个文件，Live 的 .mov 可能在后头，这里补拉完整列表
    try {
      final m = await Api.moment(widget.moment.id);
      if (!mounted) return;
      if (m.urls.length > _allUrls.length) setState(() => _allUrls = List<String>.from(m.urls));
    } catch (_) {}
  }

  void _setup(String url) {
    _vc?.dispose();
    _vc = null;
    if (!_vidRe.hasMatch(url)) {
      setState(() {});
      return;
    }
    final c = VideoPlayerController.networkUrl(Uri.parse(url));
    _vc = c;
    c.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      c.setLooping(true);
      c.play();
    }).catchError((e) {
      // 初始化失败（容器不支持该编码）→ 回退成静态图
      if (mounted) setState(() => _vc = null);
    });
    setState(() {});
  }

  /// Live：原地播放（点 LIVE 或长按画面），播完自动回到静态图
  Future<void> _toggleLive({bool? force}) async {
    final want = force ?? !_livePlaying;
    if (!want) {
      await _stopLive();
      return;
    }
    if (_videos.isEmpty) await _loadFull();
    final v = _videos;
    if (v.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('此实况没有附带视频，仅图片')));
      }
      return;
    }
    // 当前这张图对应的实况视频（序号能对上就用对应的，否则用第一个）
    final url = _idx < v.length ? v[_idx] : v.first;
    await _stopLive();
    final c = VideoPlayerController.networkUrl(Uri.parse(url));
    _liveVc = c;
    try {
      await c.initialize();
      if (!mounted) { await c.dispose(); return; }
      c.setLooping(false);
      c.addListener(_liveListener);
      setState(() { _livePlaying = true; _idx = _idx; });
      await c.play();
    } catch (_) {
      if (mounted) {
        setState(() => _livePlaying = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('该实况视频格式暂不支持播放')));
      }
    }
  }

  void _liveListener() {
    final c = _liveVc;
    if (c == null) return;
    final v = c.value;
    if (_livePlaying && v.isInitialized && v.position >= v.duration && v.duration > Duration.zero) {
      _stopLive();
    }
  }

  Future<void> _stopLive() async {
    final c = _liveVc;
    _liveVc = null;
    if (mounted && _livePlaying) setState(() => _livePlaying = false);
    if (c != null) {
      c.removeListener(_liveListener);
      try { await c.pause(); } catch (_) {}
      await c.dispose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) { _vc?.pause(); _stopLive(); }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _vc?.dispose();
    _liveVc?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.moment;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Row(children: [
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back, color: Colors.white)),
            if (m.type == 'live_photo')
              GestureDetector(
                onTap: () => _toggleLive(),
                child: Container(
                  margin: const EdgeInsets.only(left: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: _livePlaying ? Colors.white : Colors.black38,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white54, width: 1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.radio_button_checked, size: 15,
                        color: _livePlaying ? Colors.black : Colors.white),
                    const SizedBox(width: 5),
                    Text('LIVE', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700,
                        color: _livePlaying ? Colors.black : Colors.white)),
                  ]),
                ),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Text('${_idx + 1} / ${(_isVideoType ? _allUrls.length : (_images.isEmpty ? _allUrls.length : _images.length))}',
                  style: const TextStyle(color: Colors.white, fontSize: 15)),
            ),
          ]),
          Expanded(
            child: Builder(builder: (_) {
              final list = _isVideoType ? _allUrls : (_images.isEmpty ? _allUrls : _images);
              return Stack(children: [
                GestureDetector(
                  onLongPressStart: m.type == 'live_photo' ? (_) => _toggleLive(force: true) : null,
                  onLongPressEnd: m.type == 'live_photo' ? (_) => _toggleLive(force: false) : null,
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: list.length,
                    onPageChanged: (i) {
                      if (m.type == 'live_photo' && _livePlaying) _stopLive();
                      if (m.type == 'video') _setup(_videos.length > i ? _videos[i] : '');
                      setState(() => _idx = i);
                    },
                    itemBuilder: (_, i) {
                      final url = list[i];
                      if (_isVideoType && i == _idx && _vc != null && _vc!.value.isInitialized) {
                        return Center(
                            child: AspectRatio(
                                aspectRatio: _vc!.value.aspectRatio, child: VideoPlayer(_vc!)));
                      }
                      if (m.type == 'live_photo' && _livePlaying && i == _idx &&
                          _liveVc != null && _liveVc!.value.isInitialized) {
                        return Center(
                            child: AspectRatio(
                                aspectRatio: _liveVc!.value.aspectRatio,
                                child: VideoPlayer(_liveVc!)));
                      }
                      return Center(child: CachedNetworkImage(cacheKey: Api.cacheKeyOf(url), imageUrl: Api.thumbUrl(url, 1080), fit: BoxFit.contain, filterQuality: FilterQuality.high, fadeInDuration: const Duration(milliseconds: 120)));
                    },
                  ),
                ),
              ]);
            }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.text, style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.45)),
              const SizedBox(height: 12),
              Row(children: [
                _act(Icons.star_border, '收藏', () async {
                  if (Api.token == null) return;
                  await Api.favorite(m.id, true);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已收藏')));
                }),
                const SizedBox(width: 24),
                _act(Icons.download, '下载', () => doDownload(context, m)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => InfoPage(moment: m))),
                  child: const Text('详情 ›', style: TextStyle(color: Colors.white, fontSize: 15)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _act(IconData i, String t, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Row(children: [
          Icon(i, color: Colors.white, size: 20),
          const SizedBox(width: 6),
          Text(t, style: const TextStyle(color: Colors.white, fontSize: 15)),
        ]),
      );
}

/// 详情整页（图文九宫格 + 浏览/收藏/下载 + 提问）
class InfoPage extends StatefulWidget {
  final Moment moment;
  const InfoPage({super.key, required this.moment});
  @override
  State<InfoPage> createState() => _InfoPageState();
}

class _InfoPageState extends State<InfoPage> {
  late Moment _m;
  List<dynamic> _questions = [];

  @override
  void initState() {
    super.initState();
    _m = widget.moment;
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final d = await Api.moment(_m.id);
      setState(() {
        _m = d;
        _questions = d.questionList;
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final tagText = _m.type == 'live_photo' ? 'LIVE' : (_m.type == 'video' ? '视频' : '图文');
    final tagColor = _m.type == 'live_photo' ? kLive : (_m.type == 'video' ? kPurple : kRed);
    return Scaffold(
      appBar: AppBar(
        title: const Text('详情'),
        actions: [IconButton(onPressed: () {}, icon: const Icon(Icons.share_outlined))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 74,
            height: 74,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: tagColor, borderRadius: BorderRadius.circular(16)),
            child: Text(tagText,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(_m.text,
                  style: const TextStyle(fontSize: 16, height: 1.5, color: kText))),
        ]),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: _m.urls.map((u) => ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(cacheKey: Api.cacheKeyOf(u), imageUrl: u, fit: BoxFit.cover),
              )).toList(),
        ),
        const SizedBox(height: 16),
        Text('浏览 ${_m.views}　收藏 ${_m.fav}　下载 ${_m.dl}',
            style: const TextStyle(color: kSub, fontSize: 13)),
        const Divider(height: 30),
        Text('提问 (${_questions.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (_questions.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
                child: Text('暂无提问，点击下方“提问”按钮发起提问',
                    style: TextStyle(color: Color(0xFFC0C0C0), fontSize: 13))),
          )
        else
          ..._questions.map((q) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration:
                    BoxDecoration(color: const Color(0xFFF7F7F7), borderRadius: BorderRadius.circular(12)),
                child: Text('${q['nickname']}：${q['text']}',
                    style: const TextStyle(fontSize: 13.5, height: 1.5)),
              )),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFF0F0F0)))),
          child: Row(children: [
            _bar(Icons.star_border, '收藏', () async {
              if (Api.token == null) return;
              await Api.favorite(_m.id, true);
              _refresh();
            }),
            _bar(Icons.sentiment_dissatisfied, '不喜欢', () => Navigator.pop(context)),
            _bar(Icons.chat_bubble_outline, '提问', () async {
              if (Api.token == null) return;
              final text = await _askDialog();
              if (text == null || text.isEmpty) return;
              try {
                await Api.ask(_m.id, text);
                _refresh();
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }),
            _bar(Icons.download, '下载', () => doDownload(context, _m)),
          ]),
        ),
      ),
    );
  }

  Future<String?> _askDialog() async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('提问'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: '输入你的问题')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('提交')),
        ],
      ),
    );
  }

  Widget _bar(IconData i, String t, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(i, size: 22, color: const Color(0xFF666666)),
            const SizedBox(height: 3),
            Text(t, style: const TextStyle(fontSize: 11, color: Color(0xFF666666))),
          ]),
        ),
      );
}
