import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'media_files.dart';

/// 스티커 만들기: 사진 배경 지우기, 글자·이모지를 PNG 스티커로 굽기
class StickerTools {
  /// 네 모서리에서 시작해 비슷한 색을 투명하게 지운다(flood fill). 새 PNG의 상대 경로.
  static Future<String> cutout(String relPath, {double tolerance = 40}) async {
    final bytes = await File(MediaFiles.instance.resolve(relPath)).readAsBytes();
    final probe = await ui.instantiateImageCodec(bytes);
    final full = (await probe.getNextFrame()).image;
    final k = math.min(1.0, 512 / math.max(full.width, full.height));
    final w = (full.width * k).round(), h = (full.height * k).round();
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: w, targetHeight: h);
    final img = (await codec.getNextFrame()).image;
    final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer.asUint8List();
    removeBackground(data, w, h, tolerance);
    return _savePng(data, w, h, 'cut');
  }

  /// RGBA 픽셀에서 모서리와 이어진 비슷한 색을 투명하게(테스트용으로 분리)
  static void removeBackground(Uint8List a, int w, int h, double tol) {
    final vis = Uint8List(w * h);
    for (final s0 in [0, w - 1, (h - 1) * w, w * h - 1]) {
      final r0 = a[s0 * 4], g0 = a[s0 * 4 + 1], b0 = a[s0 * 4 + 2];
      final st = <int>[s0];
      while (st.isNotEmpty) {
        final p = st.removeLast();
        if (vis[p] == 1) continue;
        vis[p] = 1;
        final q = p * 4;
        final dr = a[q] - r0, dg = a[q + 1] - g0, db = a[q + 2] - b0;
        if (a[q + 3] != 0 && math.sqrt(dr * dr + dg * dg + db * db) > tol * 1.73) continue;
        a[q + 3] = 0;
        final x = p % w;
        if (x > 0) st.add(p - 1);
        if (x < w - 1) st.add(p + 1);
        if (p >= w) st.add(p - w);
        if (p < w * (h - 1)) st.add(p + w);
      }
    }
  }

  /// 글자나 이모지를 투명 PNG로
  static Future<String> renderText(String text, Color color) async {
    const fs = 96.0;
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w600, color: color, height: 1.25)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    final w = (tp.width + 24).ceil(), h = (tp.height + 16).ceil();
    final rec = ui.PictureRecorder();
    tp.paint(Canvas(rec), const Offset(12, 8));
    final img = await rec.endRecording().toImage(w, h);
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return _write(png, 'sticker');
  }

  /// 사진 스티커를 내 스티커 팩용 작은 PNG로(최대 256px)
  static Future<String> shrink(String relPath) async {
    final bytes = await File(MediaFiles.instance.resolve(relPath)).readAsBytes();
    final probe = (await (await ui.instantiateImageCodec(bytes)).getNextFrame()).image;
    final k = math.min(1.0, 256 / math.max(probe.width, probe.height));
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: (probe.width * k).round(), targetHeight: (probe.height * k).round());
    final img = (await codec.getNextFrame()).image;
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return _write(png, 'pack');
  }

  static Future<String> _savePng(Uint8List rgba, int w, int h, String prefix) async {
    final buf = await ui.ImmutableBuffer.fromUint8List(rgba);
    final desc = ui.ImageDescriptor.raw(buf, width: w, height: h, pixelFormat: ui.PixelFormat.rgba8888);
    final img = (await (await desc.instantiateCodec()).getNextFrame()).image;
    final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return _write(png, prefix);
  }

  static Future<String> _write(Uint8List png, String prefix) async {
    final rel = await MediaFiles.instance.reserve('.png', prefix: prefix);
    await File(MediaFiles.instance.resolve(rel)).writeAsBytes(png);
    return rel;
  }
}
