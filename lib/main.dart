import 'package:flutter/material.dart';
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
