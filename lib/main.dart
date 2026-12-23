import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'screens/login.dart';
import 'screens/library.dart';
import 'screens/inspire.dart';
import 'screens/moments.dart';
import 'screens/me.dart';
import 'screens/resources.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Api.loadToken();
  if (Api.token != null) {
    try {
      await Api.me();
    } catch (_) {
      await Api.saveToken(null);
    }
  }
  runApp(const XyqApp());
}

class XyqApp extends StatelessWidget {
  const XyqApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '木子素材库',
        debugShowCheckedModeBanner: false,
        theme: appTheme(),
        home: const Root(),
      );
}

class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  int _idx = 0;

  final _pages = const [
    MemberGate(child: LibraryPage()),
    ResourceListPage(),
    MemberGate(child: InspirePage()),
    MemberGate(child: MomentsPage()),
    MePage(),
  ];

  @override
  void initState() {
    super.initState();
    if (Api.token == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LoginPage()));
      });
    }
    _checkUpdate();
  }

  Future<void> _checkUpdate() async {
    try {
      final d = await Api.appVersionInfo();
      final force = d['force'] == true;
      final min = (d['min'] ?? '').toString();
      if (force && Api.compareVersion(Api.appVersion, min) < 0 && mounted) {
        final url = Platform.isIOS ? (d['iosUrl'] ?? '').toString() : (d['androidUrl'] ?? '').toString();
        showDialog(context: context, barrierDismissible: false, builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('发现新版本'),
            content: Text('${d['note'] ?? ''}\n当前版本 ${Api.appVersion}，最新 ${d['latest'] ?? ''}'),
            actions: [TextButton(onPressed: () {
              final uri = Uri.tryParse(url);
              if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
            }, child: const Text('去更新'))],
          ),
        ));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _idx, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: kRed,
        unselectedItemColor: const Color(0xFF8A8A8A),
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.blur_circular), label: '素材库'),
          BottomNavigationBarItem(icon: Icon(Icons.folder_zip_outlined), label: '资源'),
          BottomNavigationBarItem(icon: Icon(Icons.auto_awesome), label: '找灵感'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: '朋友圈'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: '我的'),
        ],
      ),
    );
  }
}
