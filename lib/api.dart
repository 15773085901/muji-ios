import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/services.dart';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'config.dart';

class Moment {
  final int id;
  final String type; // image | video | live_photo
  final String text;
  final String time;
  final List<String> files;
  final List<String> urls;
  final int fav;
  final int dl;
  final int views;
  final int questions;
  final List<Map<String, dynamic>> questionList;
  final String cover;

  Moment({
    required this.id,
    required this.type,
    required this.text,
    required this.time,
    required this.files,
    required this.urls,
    this.fav = 0,
    this.dl = 0,
    this.views = 0,
    this.questions = 0,
    this.questionList = const [],
    this.cover = '',
  });

  factory Moment.fromJson(Map<String, dynamic> j) {
    final files = (j['files'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];
    final urls = (j['urls'] as List?)?.map((e) => e.toString()).toList() ??
        files.map(Config.media).toList();
    return Moment(
      id: j['id'] as int,
      type: (j['type'] ?? 'image') as String,
      text: (j['text'] ?? '') as String,
      time: (j['time'] ?? '') as String,
      files: files,
      urls: urls,
      fav: (j['fav'] ?? 0) as int,
      dl: (j['dl'] ?? 0) as int,
      views: (j['views'] ?? 0) as int,
      questions: (j['questions'] ?? 0) as int,
      cover: (j['cover'] ?? '') as String,
      questionList: ((j['questionList'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }

  bool get isVideo => type == 'video' ||
      (files.isNotEmpty && RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false).hasMatch(files.first));
  String get coverUrl {
    if (cover.isNotEmpty) return cover;
    for (final u in urls) {
      if (!RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false).hasMatch(u)) return u;
    }
    return urls.isNotEmpty ? urls.first : '';
  }
  String? get videoUrl {
    for (var i = 0; i < files.length; i++) {
      if (RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false).hasMatch(files[i])) return urls[i];
    }
    return null;
  }
}

class Category {
  final int id;
  final String name;
  final List<Category> children;
  Category({required this.id, required this.name, required this.children});
  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as int,
        name: j['name'] as String,
        children: (j['children'] as List? ?? [])
            .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

/// 登录态变化信号：登录/退出后 +1，界面监听它刷新
final ValueNotifier<int> authTick = ValueNotifier<int>(0);

class Api {
  /// 图片走 CDN 缩略（COS 图片处理），大图加载快很多
  static String thumbUrl(String u, [int w = 400]) {
    if (u.isEmpty) return u;
    if (RegExp(r'\.(mp4|mov|m4v)(\?|$)', caseSensitive: false).hasMatch(u)) return u;
    if (!u.contains('myqcloud.com')) return u;
    if (u.contains('imageMogr2')) return u;
    return '$u${u.contains('?') ? '&' : '?'}imageMogr2/thumbnail/${w}x/quality/80';
  }

  /// 缓存键：去掉签名/参数，签名换一批也能命中本地缓存
  static String cacheKeyOf(String u) => u.split('?').first;

  static const String appVersion = '4.8.4';
  static String? token;
  static String deviceId = '';
  static String deviceBrand = 'google';
  static Map<String, dynamic>? user;

  static Future<void> loadToken() async {
    final sp = await SharedPreferences.getInstance();
    token = sp.getString('token');
    deviceId = sp.getString('device_id') ?? '';
    if (deviceId.isEmpty) {
      final rnd = Random();
      deviceId = 'd${DateTime.now().microsecondsSinceEpoch}${rnd.nextInt(9000) + 1000}';
      await sp.setString('device_id', deviceId);
    }
    try {
      final cachedBrand = sp.getString('device_brand');
      if (cachedBrand != null && cachedBrand.isNotEmpty) {
        deviceBrand = cachedBrand;
      } else if (Platform.isAndroid) {
        final info = await const MethodChannel('xyq/device').invokeMapMethod('getDeviceInfo');
        final src = (((info?['manufacturer'] ?? '') as String) + ' ' + ((info?['brand'] ?? '') as String)).toLowerCase();
        if (src.contains('xiaomi') || src.contains('redmi') || src.contains('poco')) {
          deviceBrand = 'xiaomi';
        } else if (src.contains('oppo') || src.contains('oneplus') || src.contains('realme')) {
          deviceBrand = 'oppo';
        } else if (src.contains('vivo') || src.contains('iqoo')) {
          deviceBrand = 'vivo';
        } else {
          deviceBrand = 'google';
        }
        await sp.setString('device_brand', deviceBrand);
      }
    } catch (_) {}
  }

  static Future<void> saveToken(String? t) async {
    token = t;
    final sp = await SharedPreferences.getInstance();
    if (t == null) {
      await sp.remove('token');
    } else {
      await sp.setString('token', t);
    }
  }

  static Map<String, String> get headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (deviceId.isNotEmpty) 'X-Device': deviceId,
        'X-App-Version': appVersion,
        'X-Brand': deviceBrand,
      };

  static int compareVersion(String a, String b) {
    final pa = a.replaceFirst(RegExp(r'^v'), '').split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final pb = b.replaceFirst(RegExp(r'^v'), '').split('.').map((x) => int.tryParse(x) ?? 0).toList();
    final n = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < n; i++) {
      final x = i < pa.length ? pa[i] : 0, y = i < pb.length ? pb[i] : 0;
      if (x != y) return x > y ? 1 : -1;
    }
    return 0;
  }

  static Future<String> aiTicket() async {
    final d = Map<String, dynamic>.from(await _req('GET', '/ai/ticket'));
    return (d['url'] ?? '').toString();
  }

  static Future<Map<String, dynamic>> appVersionInfo() async {
    final d = await _req('GET', '/app/version');
    return Map<String, dynamic>.from(d as Map);
  }

  static Future<dynamic> _req(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('${Config.apiBase}$path');
    late http.Response r;
    if (method == 'GET') {
      r = await http.get(uri, headers: headers).timeout(const Duration(seconds: 20));
    } else {
      r = await http
          .post(uri, headers: headers, body: jsonEncode(body ?? {}))
          .timeout(const Duration(seconds: 20));
    }
    final js = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    if (r.statusCode >= 400) {
      throw ApiException(js['message']?.toString() ?? '请求失败', r.statusCode);
    }
    return js['data'] ?? js;
  }

  static Future<List<Moment>> moments({
    int page = 1,
    int size = 20,
    String type = 'all',
    String gender = '',
    String sort = 'new',
    String q = '',
    int seed = 1,
  }) async {
    final qs = {
      'page': '$page',
      'size': '$size',
      'type': type,
      'gender': gender,
      'sort': sort,
      'seed': '$seed',
      if (q.isNotEmpty) 'q': q,
    };
    final data = await _req('GET', '/moments?${Uri(queryParameters: qs).query}');
    final list = (data['list'] as List).map((e) => Moment.fromJson(Map<String, dynamic>.from(e)));
    return list.toList();
  }

  static Future<Moment> moment(int id) async =>
      Moment.fromJson(Map<String, dynamic>.from(await _req('GET', '/moments/$id')));

  static Future<List<Category>> categories() async {
    final data = await _req('GET', '/categories') as List;
    return data.map((e) => Category.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<Map<String, dynamic>> sendCode(String phone) async =>
      Map<String, dynamic>.from(await _req('POST', '/auth/sms/send', {'phone': phone}));

  static Future<void> login(String phone, String code) async {
    final d = Map<String, dynamic>.from(
        await _req('POST', '/auth/sms/login', {'phone': phone, 'code': code}));
    await saveToken(d['token'] as String);
    user = Map<String, dynamic>.from(d['user']);
    authTick.value++;
  }

  // ---- 邮箱注册 / 登录 / 找回密码 ----
  static Future<Map<String, dynamic>> emailSend(String email, String scene) async =>
      Map<String, dynamic>.from(await _req('POST', '/auth/email/send', {'email': email, 'scene': scene}));

  static Future<void> emailRegister(String email, String password, String code) async {
    final d = Map<String, dynamic>.from(await _req('POST', '/auth/email/register',
        {'email': email, 'password': password, 'code': code}));
    await saveToken(d['token'] as String);
    user = Map<String, dynamic>.from(d['user']);
    authTick.value++;
  }

  static Future<void> emailLogin(String email, String password) async {
    final d = Map<String, dynamic>.from(await _req('POST', '/auth/email/login',
        {'email': email, 'password': password}));
    await saveToken(d['token'] as String);
    user = Map<String, dynamic>.from(d['user']);
    authTick.value++;
  }

  static Future<void> emailReset(String email, String code, String password) async =>
      _req('POST', '/auth/email/reset', {'email': email, 'code': code, 'password': password});

  static String vipTitle = '高维会员';
  static List<Map<String, dynamic>> aiPacks = [];

  static Future<void> me() async {
    final d = Map<String, dynamic>.from(await _req('GET', '/auth/me'));
    user = Map<String, dynamic>.from(d['user']);
    authTick.value++;
  }

  static Future<void> logout() async {
    try {
      await _req('POST', '/auth/logout', {});
    } catch (_) {}
    await saveToken(null);
    user = null;
    authTick.value++;
  }

  static Future<void> favorite(int id, bool on) async =>
      _req(on ? 'POST' : 'DELETE', '/favorites/$id', {});

  static Future<List<Moment>> favorites() async {
    final d = await _req('GET', '/favorites');
    return (d['list'] as List).map((e) => Moment.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  static Future<List<Moment>> downloads() async {
    final d = await _req('GET', '/user/downloads');
    final raw = (d['list'] as List?) ?? [];
    final out = <Moment>[];
    final seen = <int>{};
    for (final e in raw) {
      final m = (e is Map) ? e['moment'] : null;
      if (m == null) continue;
      final mm = Moment.fromJson(Map<String, dynamic>.from(m));
      if (seen.add(mm.id)) out.add(mm);
    }
    return out;
  }

  static Future<Map<String, dynamic>> download(int id) async =>
      Map<String, dynamic>.from(await _req('POST', '/download/$id', {'all': true}));

  static Future<List<Map<String, dynamic>>> plans() async {
    final d = await _req('GET', '/membership/plans');
    if (d['title'] != null) vipTitle = d['title'].toString();
    aiPacks = ((d['aiPacks'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e)).toList();
    return (d['list'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<Map<String, dynamic>> redeem(String code) async =>
      Map<String, dynamic>.from(await _req('POST', '/pay/redeem', {'code': code}));

  static Future<List<String>> aiCopy(String text) async {
    final d = await _req('POST', '/ai/copy', {'text': text});
    return (d['list'] as List).map((e) => e.toString()).toList();
  }

  static Future<List<Map<String, dynamic>>> resources() async {
    final d = await _req('GET', '/resources');
    return (d['list'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<Map<String, dynamic>> resource(String id) async =>
      Map<String, dynamic>.from(await _req('GET', '/resources/$id'));

  static Future<List<Map<String, dynamic>>> menu() async {
    final d = await _req('GET', '/app/menu');
    return (d['items'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<Map<String, dynamic>> getResource(String id) async =>
      Map<String, dynamic>.from(await _req('POST', '/resources/$id/get', {}));

  static Future<Map<String, dynamic>> quota() async =>
      Map<String, dynamic>.from(await _req('GET', '/user/quota'));

  static Future<List<Map<String, dynamic>>> integrations() async {
    final d = await _req('GET', '/integrations');
    return (d['list'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> changePassword(String password) async =>
      _req('POST', '/auth/password', {'password': password});

  static Future<void> ask(int momentId, String text) async =>
      _req('POST', '/questions/$momentId', {'text': text});
}

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}
