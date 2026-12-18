import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../models/models.dart';
import 'media_files.dart';

/// 사진에서 대표색 뽑기(콜라주 자동 배경, 꾸미기 추천 색).
/// 48x48로 줄인 뒤 4비트 색 칸으로 모아 많은 순, 서로 충분히 다른 색만 고른다.
class Palette {
  static final _cache = <String, List<Color>>{};

  static Future<List<Color>> of(MediaItem m, [int n = 3]) async {
    final key = '${m.path}#$n';
    final hit = _cache[key];
    if (hit != null) return hit;
    if (m.isVideo) return _cache[key] = const [];
    try {
      final bytes = m.isAsset ? (await rootBundle.load(m.path)).buffer.asUint8List() : await File(MediaFiles.instance.resolve(m.path)).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 48, targetHeight: 48);
      final img = (await codec.getNextFrame()).image;
      final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final px = <int>[for (var i = 0; i < data.lengthInBytes; i++) data.getUint8(i)];
      return _cache[key] = dominant(px, n);
    } catch (_) {
      return _cache[key] = const [];
    }
  }

  /// RGBA 바이트 목록에서 대표색 [n]개
  static List<Color> dominant(List<int> rgba, int n) {
    final groups = <int, List<int>>{};
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] < 128) continue;
      final k = ((rgba[i] >> 4) << 8) | ((rgba[i + 1] >> 4) << 4) | (rgba[i + 2] >> 4);
      final g = groups.putIfAbsent(k, () => [0, 0, 0, 0]);
      g[0]++;
      g[1] += rgba[i];
      g[2] += rgba[i + 1];
      g[3] += rgba[i + 2];
    }
    final all = groups.values.map((g) => [g[1] / g[0], g[2] / g[0], g[3] / g[0], g[0].toDouble()]).toList()..sort((a, b) => b[3].compareTo(a[3]));
    final out = <List<double>>[];
    for (final p in all) {
      double d(List<double> q) => ((p[0] - q[0]) * (p[0] - q[0]) + (p[1] - q[1]) * (p[1] - q[1]) + (p[2] - q[2]) * (p[2] - q[2]));
      if (out.every((q) => d(q) > 60 * 60)) out.add(p);
      if (out.length >= n) break;
    }
    return [for (final p in out) Color.fromARGB(255, p[0].round(), p[1].round(), p[2].round())];
  }

  /// 여러 사진의 대표색을 모아 채도 높은 순으로, 서로 다른 색 [n]개. 모자라면 파스텔로 채운다.
  static Future<List<Color>> mesh(List<MediaItem> media, [int n = 5]) async {
    final cols = <Color>[];
    for (final m in media.where((e) => !e.isVideo).take(10)) {
      cols.addAll(await of(m, 3));
    }
    double chroma(Color c) {
      final r = c.r, g = c.g, b = c.b;
      final mx = [r, g, b].reduce((a, b) => a > b ? a : b), mn = [r, g, b].reduce((a, b) => a < b ? a : b);
      return mx - mn;
    }

    cols.sort((a, b) => chroma(b).compareTo(chroma(a)));
    final out = <Color>[];
    for (final c in cols) {
      if (out.length >= n) break;
      if (out.every((q) => ((c.r - q.r).abs() + (c.g - q.g).abs() + (c.b - q.b).abs()) > .4)) out.add(c);
    }
    const fb = [Color(0xFFFFB0C4), Color(0xFFA0C4FF), Color(0xFFBEEBCD), Color(0xFFFFDEA0), Color(0xFFC8B0FF)];
    for (var i = 0; out.length < 4; i++) {
      out.add(fb[i % fb.length]);
    }
    // 살짝 밝게
    return [for (final c in out) Color.lerp(c, const Color(0xFFFFFFFF), .18)!];
  }
}
