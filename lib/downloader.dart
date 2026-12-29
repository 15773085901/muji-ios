import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'api.dart';

class DownloadResult {
  final int ok;
  final int total;
  final String error;
  DownloadResult(this.ok, this.total, this.error);
}

class Downloader {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 25),
    receiveTimeout: const Duration(minutes: 5),
    followRedirects: true,
    validateStatus: (s) => s != null && s < 500,
  ));

  static Future<T> _retry<T>(Future<T> Function() fn, {int tries = 4}) async {
    Object? last;
    for (var i = 0; i < tries; i++) {
      try {
        return await fn();
      } catch (e) {
        last = e;
        if (i < tries - 1) {
          await Future<void>.delayed(Duration(milliseconds: 400 * (i + 1)));
        }
      }
    }
    throw last!;
  }

  static Future<DownloadResult> saveMoment(Moment m, {void Function(int done, int total)? onProgress}) async {
    if (Api.deviceId.isNotEmpty) _dio.options.headers['X-Device'] = Api.deviceId;
    final d = await _retry(() => Api.download(m.id));
    var urls = (d['urls'] as List?)?.map((e) => e.toString()).toList() ?? m.urls;
    if (urls.isEmpty) return DownloadResult(0, 0, '没有可下载的文件');

    // iOS：实况保存为系统 Live Photo（图 + mov 配对，原生 Photos 框架写入）
    if (m.type == 'live_photo' && Platform.isIOS) {
      final fList = (d['files'] as List?)?.map((e) => e.toString()).toList() ?? m.files;
      final uList = (d['urls'] as List?)?.map((e) => e.toString()).toList() ?? m.urls;
      final imgs = <int>[], vids = <int>[];
      for (var i = 0; i < uList.length; i++) {
        final f = i < fList.length ? fList[i] : uList[i].split('?').first;
        if (RegExp(r'\.(jpe?g|png|webp)$', caseSensitive: false).hasMatch(f)) imgs.add(i);
        else if (RegExp(r'\.(mov|mp4|m4v)$', caseSensitive: false).hasMatch(f)) vids.add(i);
      }
      final n = imgs.length < vids.length ? imgs.length : vids.length;
      final tmp = await getTemporaryDirectory();
      var ok2 = 0;
      var err = '';
      for (var k = 0; k < n; k++) {
        final imgPath = '${tmp.path}/${m.id}_lp_$k.jpg';
        final vidPath = '${tmp.path}/${m.id}_lp_$k.mov';
        try {
          await _retry(() => _dio.download(uList[imgs[k]], imgPath));
          await _retry(() => _dio.download(uList[vids[k]], vidPath));
          final r = await const MethodChannel('xyq/livephoto').invokeMethod('saveLivePhoto', {
            'image': imgPath,
            'video': vidPath,
          });
          if (r == true) { ok2++; } else if (err.isEmpty) { err = '保存实况失败'; }
        } catch (e) {
          if (err.isEmpty) err = e.toString();
        }
        try { await File(imgPath).delete(); } catch (_) {}
        try { await File(vidPath).delete(); } catch (_) {}
      }
      if (n > 0) return DownloadResult(ok2, n, err);
    }

    // 安卓：实况下载为单张「动态照片」（JPEG 内嵌 MP4，Motion Photo 格式）
    if (m.type == 'live_photo') {
      final live = (d['live'] as List?)?.map((e) => e.toString()).toList() ?? <String>[];
      if (live.isNotEmpty) {
        urls = live;
      } else {
        final vids = urls.where((u) => RegExp(r'\.(mov|mp4|m4v)(\?|$)', caseSensitive: false).hasMatch(u)).toList();
        if (vids.isNotEmpty) urls = vids;
      }
    }

    bool galOk = false;
    try {
      galOk = await Gal.hasAccess() || await Gal.requestAccess();
    } catch (e) {
      galOk = false;
    }
    final tmp = await getTemporaryDirectory();
    final fallbackDir = Directory('${(await getApplicationDocumentsDirectory()).path}/下载');
    if (!await fallbackDir.exists()) await fallbackDir.create(recursive: true);

    var ok = 0;
    var firstErr = '';
    var done = 0;
    final total = urls.length;
    Future<void> one(String url) async {
      var name = Uri.parse(url).pathSegments.isNotEmpty
          ? Uri.parse(url).pathSegments.last : 'file_${DateTime.now().millisecondsSinceEpoch}';
      if (m.type == 'live_photo' && url.contains('/livephoto/')) {
        // Android 动态照片规范要求文件名以 MP.jpg 结尾（如 xxxMP.jpg），否则相册会忽略内嵌视频
        final base = name.replaceAll(RegExp(r'\.(jpe?g)$', caseSensitive: false), '');
        name = '${m.id}_${base}MP.jpg';
      }
      final path = '${tmp.path}/$name';
      final isVideo = RegExp(r'\.(mp4|mov|m4v)$', caseSensitive: false).hasMatch(name);
      try {
        final resp = await _retry(() => _dio.download(url, path));
        if (resp.statusCode != 200) {
          if (firstErr.isEmpty) firstErr = '源文件不存在(${resp.statusCode})';
        } else {
          final f = File(path);
          if (!await f.exists() || await f.length() == 0) {
            if (firstErr.isEmpty) firstErr = '下载得到空文件';
          } else {
            if (galOk) {
              try {
                if (isVideo) {
                  await Gal.putVideo(path);
                } else {
                  await Gal.putImage(path);
                }
              } catch (e) {
                if (firstErr.isEmpty) firstErr = '写入相册失败：$e';
                await f.copy('${fallbackDir.path}/$name');
              }
            } else {
              await f.copy('${fallbackDir.path}/$name');
            }
            ok++;
            try { await f.delete(); } catch (_) {}
          }
        }
      } catch (e) {
        if (firstErr.isEmpty) firstErr = '$e';
      }
      done++;
      onProgress?.call(done, total);
    }

    if (m.type == 'live_photo' && total > 1) {
      // 实况多张：4 路并发下载（服务端也会并行生成），避免十几张串行等太久
      final queue = List<String>.from(urls);
      Future<void> worker() async {
        while (queue.isNotEmpty) {
          final u = queue.removeAt(0);
          await one(u);
        }
      }
      await Future.wait(List.generate(total < 4 ? total : 4, (_) => worker()));
    } else {
      for (final url in urls) { await one(url); }
    }
    return DownloadResult(ok, urls.length, firstErr);
  }
}
