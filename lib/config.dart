/// 全局配置：后端地址 + 媒体 CDN（腾讯云 COS 香港桶，免备案）
class Config {
  /// 你的 Node 后端地址（本地调试用 10.0.2.2 指向宿主机）
  static const String apiBase = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://10.0.2.2:7801/api/v1',
  );

  /// 媒体直链前缀（COS 默认域名，香港桶免备案）
  static const String cdnBase = String.fromEnvironment(
    'CDN_BASE',
    defaultValue: 'https://xyq-media-1257188860.cos.ap-hongkong.myqcloud.com',
  );

  static String media(String rel) {
    if (rel.startsWith('http')) return rel;
    return '$cdnBase/$rel';
  }
}
