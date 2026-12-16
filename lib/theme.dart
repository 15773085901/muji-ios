import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'api.dart';

const kRed = Color(0xFFFF2442);
const kRedSoft = Color(0xFFFFE8EC);
const kPurple = Color(0xFF7B61FF);
const kLive = Color(0xFF2FA98C);
const kText = Color(0xFF333333);
const kSub = Color(0xFF999999);
const kBg = Color(0xFFF5F5F5);

class TagBadge extends StatelessWidget {
  final String type;
  final double scale;
  const TagBadge(this.type, {super.key, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (type) {
      'video' => ('视频', kPurple),
      'live_photo' => ('LIVE', kLive),
      _ => ('图片', kRed),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 3 * scale),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8 * scale)),
      child: Text(label,
          style: TextStyle(
              color: Colors.white,
              fontSize: 11 * scale,
              fontWeight: FontWeight.w600,
              letterSpacing: .3)),
    );
  }
}

class MomentCard extends StatelessWidget {
  final Moment m;
  final VoidCallback onTap;
  const MomentCard({super.key, required this.m, required this.onTap});

  /// 视频/实况没有封面时的占位（深色渐变 + 播放图标），比灰块好看
  Widget _placeholder() {
    final isVideo = m.type == 'video';
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B2F3A), Color(0xFF14161C)],
        ),
      ),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white24,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white38, width: 1),
            ),
            child: Icon(isVideo ? Icons.play_arrow_rounded : Icons.motion_photos_on,
                color: Colors.white, size: 26),
          ),
          const SizedBox(height: 8),
          Text(isVideo ? '视频' : '实况',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.05), blurRadius: 10, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                    child: m.coverUrl.isEmpty
                        ? _placeholder()
                        : CachedNetworkImage(
                            cacheKey: Api.cacheKeyOf(m.coverUrl),
                            imageUrl: Api.thumbUrl(m.coverUrl, 400),
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
                            placeholder: (_, __) => _placeholder(),
                            errorWidget: (_, __, ___) => _placeholder(),
                          ),
                  ),
                  Positioned(left: 8, top: 8, child: TagBadge(m.type)),
                  if (m.type == 'video')
                    const Positioned(
                      right: 8,
                      bottom: 8,
                      child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.black45,
                          child: Icon(Icons.play_arrow, size: 18, color: Colors.white)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: Text(
                m.text.isEmpty ? '（无文案）' : m.text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14.5, height: 1.45, color: kText),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
              child: Row(
                children: [
                  const Icon(Icons.star_border, size: 14, color: Color(0xFFF5A623)),
                  Text(' ${m.fav}', style: const TextStyle(fontSize: 12, color: kSub)),
                  const SizedBox(width: 12),
                  const Icon(Icons.download, size: 14, color: kSub),
                  Text(' ${m.dl}', style: const TextStyle(fontSize: 12, color: kSub)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

InputDecoration pillInput(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFFBFBFBF), fontSize: 15),
      filled: true,
      fillColor: kBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
    );

ThemeData appTheme() => ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: Colors.white,
      primaryColor: kRed,
      colorScheme: ColorScheme.fromSeed(seedColor: kRed),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: kText, fontSize: 18, fontWeight: FontWeight.w700),
        iconTheme: IconThemeData(color: kText),
      ),
    );
