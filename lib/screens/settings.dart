import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api.dart';
import '../theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _pwd = TextEditingController();
  final _pwd2 = TextEditingController();
  bool _busy = false;

  Future<void> _changePwd() async {
    if (Api.token == null) return _tip('请先登录');
    final p1 = _pwd.text, p2 = _pwd2.text;
    if (p1.length < 6) return _tip('密码至少 6 位');
    if (p1 != p2) return _tip('两次输入不一致');
    setState(() => _busy = true);
    try {
      await Api.changePassword(p1);
      _pwd.clear(); _pwd2.clear();
      _tip('密码已修改，下次用新密码登录');
    } catch (e) {
      _tip(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _tip(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('修改密码', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        TextField(controller: _pwd, obscureText: true, decoration: pillInput('新密码（≥6 位）')),
        const SizedBox(height: 12),
        TextField(controller: _pwd2, obscureText: true, decoration: pillInput('再次输入新密码')),
        const SizedBox(height: 14),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: _busy ? null : _changePwd,
            style: ElevatedButton.styleFrom(backgroundColor: kRed, shape: StadiumBorder()),
            child: Text(_busy ? '提交中…' : '保存新密码',
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          ),
        ),
        const SizedBox(height: 28),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('清理图片缓存'),
          subtitle: const Text('清除本地缓存的封面/图片'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await CachedNetworkImage.evictFromCache('');
            PaintingBinding.instance.imageCache.clear();
            _tip('缓存已清理');
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('关于'),
          subtitle: const Text('木子素材库 v1.4.0'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showAboutDialog(context: context, applicationName: '木子素材库', applicationVersion: '1.4.0'),
        ),
      ]),
    );
  }
}
