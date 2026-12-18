import 'dart:convert';
import 'dart:io';

/// 음악 위젯: 곡 링크(Spotify, Apple Music, YouTube Music, YouTube, SoundCloud)에서 곡 정보를 읽는다.
/// 재생은 원래 서비스에서(사용자 계정으로) 하므로 링크만 저장한다.
class MusicInfo {
  const MusicInfo({this.title = '', this.artist = '', this.cover});
  final String title, artist;
  final String? cover;
}

class Music {
  static const names = {'spotify': 'Spotify', 'apple': 'Apple Music', 'ytm': 'YouTube Music', 'yt': 'YouTube', 'sc': 'SoundCloud'};

  /// 링크가 어느 서비스인지. 지원하지 않으면 null.
  static String? platform(String raw) {
    final u = Uri.tryParse(raw.trim());
    if (u == null || !(u.scheme == 'http' || u.scheme == 'https') || u.host.isEmpty) return null;
    final h = u.host.replaceFirst(RegExp(r'^www\.'), '');
    if (h == 'spotify.com' || h.endsWith('.spotify.com') || h == 'spotify.link') return 'spotify';
    if (h == 'music.apple.com') return 'apple';
    if (h == 'music.youtube.com') return 'ytm';
    if (h == 'youtube.com' || h.endsWith('.youtube.com') || h == 'youtu.be') return 'yt';
    if (h == 'soundcloud.com' || h.endsWith('.soundcloud.com') || h == 'snd.sc') return 'sc';
    return null;
  }

  static String? youtubeId(String raw) {
    final u = Uri.tryParse(raw);
    if (u == null) return null;
    final h = u.host.replaceFirst(RegExp(r'^www\.'), '');
    if (h == 'youtu.be') return u.pathSegments.firstOrNull;
    final v = u.queryParameters['v'];
    if (v != null) return v;
    final m = RegExp(r'/(?:shorts|embed|live)/([\w-]{6,})').firstMatch(u.path);
    return m?.group(1);
  }

  static String _pretty(String x) {
    var s = Uri.decodeComponent(x).replaceAll(RegExp(r'[-_+]+'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAllMapped(RegExp(r'(^|\s)([a-z])'), (m) => '${m[1]}${m[2]!.toUpperCase()}');
    return s;
  }

  /// 주소만 보고 짐작하는 곡 정보(네트워크 없이)
  static MusicInfo? guess(String raw, String plat) {
    final u = Uri.tryParse(raw);
    if (u == null) return null;
    final seg = u.pathSegments.where((s) => s.isNotEmpty).toList();
    if (plat == 'sc' && seg.length >= 2) return MusicInfo(artist: _pretty(seg[0].replaceFirst(RegExp(r'-?\d{5,}$'), '')), title: _pretty(seg[1]));
    if (plat == 'apple') {
      final i = seg.indexOf('album');
      if (i >= 0 && i + 1 < seg.length) return MusicInfo(title: _pretty(seg[i + 1]));
    }
    if (plat == 'yt' || plat == 'ytm') {
      final id = youtubeId(raw);
      if (id != null) return MusicInfo(cover: 'https://i.ytimg.com/vi/$id/hqdefault.jpg');
    }
    return null;
  }

  static final _client = HttpClient()..connectionTimeout = const Duration(seconds: 6);

  static Future<Map<String, dynamic>> _json(Uri u) async {
    final req = await _client.getUrl(u);
    final res = await req.close().timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    return jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
  }

  /// 서비스의 공개 oEmbed·검색 API로 곡 정보를 가져온다
  static Future<MusicInfo> fetch(String raw, String plat) async {
    final url = Uri.encodeComponent(raw);
    switch (plat) {
      case 'spotify':
        final r = await _json(Uri.parse('https://open.spotify.com/oembed?url=$url'));
        return MusicInfo(title: r['title'] as String? ?? '', cover: r['thumbnail_url'] as String?);
      case 'yt' || 'ytm':
        final r = await _json(Uri.parse('https://www.youtube.com/oembed?format=json&url=${Uri.encodeComponent(raw.replaceFirst('music.youtube.com', 'www.youtube.com'))}'));
        return MusicInfo(title: r['title'] as String? ?? '', artist: r['author_name'] as String? ?? '', cover: r['thumbnail_url'] as String?);
      case 'sc':
        final r = await _json(Uri.parse('https://soundcloud.com/oembed?format=json&url=$url'));
        var t = r['title'] as String? ?? '';
        final a = r['author_name'] as String? ?? '';
        if (a.isNotEmpty && t.endsWith(' by $a')) t = t.substring(0, t.length - a.length - 4);
        return MusicInfo(title: t, artist: a, cover: r['thumbnail_url'] as String?);
      default:
        final u = Uri.parse(raw);
        final id = u.queryParameters['i'] ?? RegExp(r'/(\d{6,})/?$').firstMatch(u.path)?.group(1);
        if (id == null) throw const FormatException('곡 번호 없음');
        final country = RegExp(r'^/([a-z]{2})/').firstMatch(u.path)?.group(1) ?? 'kr';
        final r = await _json(Uri.parse('https://itunes.apple.com/lookup?id=$id&country=$country'));
        final q = (r['results'] as List).firstOrNull as Map<String, dynamic>?;
        if (q == null) throw const FormatException('결과 없음');
        return MusicInfo(
          title: (q['trackName'] ?? q['collectionName'] ?? '') as String,
          artist: q['artistName'] as String? ?? '',
          cover: (q['artworkUrl100'] as String?)?.replaceFirst('100x100', '600x600'),
        );
    }
  }
}
