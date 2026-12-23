import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../api.dart';
import '../theme.dart';
import 'me.dart' show VipPage;

/// AI 展示面（WebView + 木子素材库会员/额度）
class AiPage extends StatefulWidget {
  const AiPage({super.key});
  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  WebViewController? _web;
  bool _loading = true;
  bool _needVip = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _needVip = false;
      _error = '';
    });
    try {
      await Api.me();
      final mem = Api.user?['membership'];
      final exp = (mem is Map) ? (mem['expireAt'] ?? '').toString() : '';
      final dt = exp.isNotEmpty ? DateTime.tryParse(exp) : null;
      final isVip = dt != null && dt.isAfter(DateTime.now());
      if (!isVip) {
        if (mounted) {
          setState(() {
            _loading = false;
            _needVip = true;
          });
        }
        return;
      }
      final url = await Api.aiTicket();
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (e) {
            if (mounted) {
              setState(() {
                _loading = false;
                _error = e.description;
              });
            }
          },
        ));
      await c.loadRequest(Uri.parse(url));
      if (mounted) setState(() => _web = c);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('AI 展示面')),
      body: _needVip
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.workspace_premium, size: 56, color: kRed),
                  const SizedBox(height: 14),
                  const Text('开通会员后可用 AI 展示面',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('会员每月赠送 AI 额度，可在 App 内开通会员',
                      style: TextStyle(color: kSub), textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const VipPage())),
                    child: const Text('去开通会员'),
                  ),
                ]),
              ),
            )
          : (_web == null && _error.isNotEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error,
                          textAlign: TextAlign.center, style: const TextStyle(color: kSub)),
                      const SizedBox(height: 14),
                      ElevatedButton(onPressed: _boot, child: const Text('重试')),
                    ]),
                  ),
                )
              : Stack(children: [
                  if (_web != null) WebViewWidget(controller: _web!),
                  if (_loading) const Center(child: CircularProgressIndicator()),
                ]),
    );
  }
}
