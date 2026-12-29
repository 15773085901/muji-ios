import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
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
      late final WebViewController c;
      c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel('XyqNative', onMessageReceived: (m) {
          final msg = m.message ?? '';
          if (msg == 'pick') _pickAndUpload();
          if (msg.startsWith('saveimg:')) _saveFromBridge(msg);
          if (msg.startsWith('dlurl:')) _downloadFromUrl(msg.substring(6));
        })
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
            c.runJavaScript("window.__xyqApp='485';");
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

  Future<void> _pickAndUpload() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 82);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      final b64 = base64Encode(bytes);
      final mime = x.name.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
      await _web?.runJavaScript(
          "window.__xyqPhoto && window.__xyqPhoto('data:$mime;base64,$b64')");
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('选择照片失败：$e')));
      }
    }
  }


  Future<void> _saveFromBridge(String msg) async {
    try {
      final rest = msg.substring('saveimg:'.length);
      final idx = rest.indexOf(':');
      final rawName = idx >= 0 ? rest.substring(0, idx) : 'ai_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final b64 = idx >= 0 ? rest.substring(idx + 1) : rest;
      final bytes = base64Decode(b64);
      final dir = await getTemporaryDirectory();
      var name = rawName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      if (name.isEmpty) name = 'ai_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final f = File('${dir.path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      var ok = await Gal.hasAccess();
      if (!ok) ok = await Gal.requestAccess();
      if (!ok) throw '没有相册权限';
      await Gal.putImage(f.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已保存到相册')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败：$e')));
      }
    }
  }


  Future<void> _downloadFromUrl(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null) throw '链接无效';
      final resp = await http.get(uri, headers: const {'User-Agent': 'Mozilla/5.0'}).timeout(const Duration(seconds: 180));
      if (resp.statusCode != 200) throw 'HTTP ${resp.statusCode}';
      final bytes = resp.bodyBytes;
      if (bytes.isEmpty) throw '下载到空文件';
      final dir = await getTemporaryDirectory();
      var name = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'ai_${DateTime.now().millisecondsSinceEpoch}.jpg';
      name = name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      if (name.isEmpty) name = 'ai_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final f = File('${dir.path}/$name');
      await f.writeAsBytes(bytes, flush: true);
      var ok = await Gal.hasAccess();
      if (!ok) ok = await Gal.requestAccess();
      if (!ok) throw '没有相册权限';
      await Gal.putImage(f.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('已保存到相册')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败：$e')));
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
