import 'package:flutter/material.dart';
import '../api.dart';
import '../theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _pwd = TextEditingController();
  final _pwd2 = TextEditingController();

  bool _agree = true;
  bool _loading = false;
  String _hint = '';
  String _mode = 'login'; // login | register | reset

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _hint = '请输入正确的邮箱');
      return;
    }
    try {
      final scene = _mode == 'reset' ? 'reset' : 'register';
      final d = await Api.emailSend(email, scene);
      final dev = d['devCode'];
      if (dev != null) {
        _code.text = dev.toString();
        setState(() => _hint = '验证码已自动填入：$dev（邮件服务未配置，测试模式）');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('验证码：$dev', style: const TextStyle(fontSize: 16)),
                  duration: const Duration(seconds: 8)));
        }
      } else {
        setState(() => _hint = '验证码已发送，请查收邮箱');
      }
    } catch (e) {
      setState(() => _hint = e.toString());
    }
  }

  Future<void> _submit() async {
    if (!_agree) {
      setState(() => _hint = '请先同意协议');
      return;
    }
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _hint = '请输入正确的邮箱');
      return;
    }
    if (_mode != 'login' && _pwd.text.length < 6) {
      setState(() => _hint = '密码至少 6 位');
      return;
    }
    if (_mode != 'login' && _pwd.text != _pwd2.text) {
      setState(() => _hint = '两次密码不一致');
      return;
    }
    setState(() { _loading = true; _hint = ''; });
    try {
      if (_mode == 'login') {
        await Api.emailLogin(email, _pwd.text);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      } else if (_mode == 'register') {
        await Api.emailRegister(email, _pwd.text, _code.text.trim());
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        await Api.emailReset(email, _code.text.trim(), _pwd.text);
        if (!mounted) return;
        setState(() { _mode = 'login'; _hint = '密码已重置，请用新密码登录'; _code.clear(); _pwd.clear(); _pwd2.clear(); });
      }
    } catch (e) {
      setState(() => _hint = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _tab(String key, String label) {
    final on = _mode == key;
    return GestureDetector(
      onTap: () => setState(() { _mode = key; _hint = ''; }),
      child: Padding(
        padding: const EdgeInsets.only(right: 22),
        child: Column(children: [
          Text(label, style: TextStyle(fontSize: 17, fontWeight: on ? FontWeight.w700 : FontWeight.normal,
              color: on ? kText : kSub)),
          const SizedBox(height: 6),
          Container(height: 3, width: 44, color: on ? kRed : Colors.transparent),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),
              Center(
                child: Container(
                  width: 92, height: 92,
                  decoration: const BoxDecoration(color: kRed, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Icon(Icons.camera, color: Colors.white, size: 46),
                ),
              ),
              const SizedBox(height: 18),
              const Center(child: Text('木子素材库',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: kRed, letterSpacing: 2))),
              const SizedBox(height: 8),
              const Center(child: Text('创作者的素材灵感库', style: TextStyle(color: kSub, fontSize: 14))),
              const SizedBox(height: 40),

              Row(children: [_tab('login', '登录'), _tab('register', '注册'), _tab('reset', '找回密码')]),
              const SizedBox(height: 26),

              TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                  decoration: pillInput('请输入邮箱')),
              const SizedBox(height: 14),

              if (_mode != 'login') ...[
                Row(children: [
                  Expanded(child: TextField(controller: _code, keyboardType: TextInputType.number,
                      decoration: pillInput('邮箱验证码'))),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _send,
                      style: ElevatedButton.styleFrom(backgroundColor: kRed,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      child: const Text('获取验证码', style: TextStyle(color: Colors.white, fontSize: 14)),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
              ],

              TextField(controller: _pwd, obscureText: true,
                  decoration: pillInput(_mode == 'login' ? '密码' : '设置密码（至少 6 位）')),
              if (_mode != 'login') ...[
                const SizedBox(height: 14),
                TextField(controller: _pwd2, obscureText: true, decoration: pillInput('再次输入密码')),
              ],

              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kRed,
                    disabledBackgroundColor: const Color(0xFFE6E6E6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_mode == 'login' ? '登录' : (_mode == 'register' ? '注册并登录' : '重置密码'),
                          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),

              if (_hint.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 10),
                    child: Text(_hint, style: const TextStyle(color: kSub, fontSize: 13))),

              TextButton(
                onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                child: const Text('游客浏览', style: TextStyle(fontSize: 16, color: kText, fontWeight: FontWeight.w600)),
              ),

              Row(children: [
                Checkbox(value: _agree, activeColor: kRed, onChanged: (v) => setState(() => _agree = v ?? true)),
                const Expanded(child: Text.rich(TextSpan(children: [
                  TextSpan(text: '我已阅读并同意 ', style: TextStyle(color: kSub, fontSize: 13)),
                  TextSpan(text: '《注册协议》', style: TextStyle(color: kRed, fontSize: 13)),
                  TextSpan(text: ' 和 ', style: TextStyle(color: kSub, fontSize: 13)),
                  TextSpan(text: '《隐私条款》', style: TextStyle(color: kRed, fontSize: 13)),
                ]))),
              ]),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
