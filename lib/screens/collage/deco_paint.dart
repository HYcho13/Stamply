import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/collage_deco.dart';

/// 0~1 고정 난수(시안의 srnd)
double srnd(num n) {
  final x = math.sin(n * 127.1) * 43758.5453;
  return x - x.floorToDouble();
}

const _pix = ['011000110', '111101111', '111111111', '111111111', '011111110', '001111100', '000111000', '000010000'];

/// 하트(32x29 기준)
Path heartPath(Size s) {
  final sx = s.width / 32, sy = s.height / 29;
  return Path()
    ..moveTo(16 * sx, 28 * sy)
    ..cubicTo(2 * sx, 18 * sy, 0, 10 * sy, 0, 7 * sy)
    ..cubicTo(0, 3 * sy, 4 * sx, 0, 8 * sx, 0)
    ..cubicTo(12 * sx, 0, 15 * sx, 2 * sy, 16 * sx, 5 * sy)
    ..cubicTo(17 * sx, 2 * sy, 20 * sx, 0, 24 * sx, 0)
    ..cubicTo(28 * sx, 0, 32 * sx, 3 * sy, 32 * sx, 7 * sy)
    ..cubicTo(32 * sx, 10 * sy, 30 * sx, 18 * sy, 16 * sx, 28 * sy)
    ..close();
}

Path starPath(Size s) {
  const pts = [50, 2, 61, 37, 98, 37, 68, 59, 79, 95, 50, 73, 21, 95, 32, 59, 2, 37, 39, 37];
  final p = Path();
  for (var i = 0; i < pts.length; i += 2) {
    final o = Offset(pts[i] / 100 * s.width, pts[i + 1] / 100 * s.height);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

Path pixelHeartPath(Size s) {
  final p = Path();
  final cw = s.width / 9, ch = s.height / 8;
  for (var y = 0; y < _pix.length; y++) {
    for (var x = 0; x < 9; x++) {
      if (_pix[y][x] == '1') p.addRect(Rect.fromLTWH(x * cw, y * ch, cw * 1.02, ch * 1.02));
    }
  }
  return p;
}

/// 찢어진 종이: 네 변이 들쭉날쭉한 다각형
Path tornPath(Size s, int seed) {
  const n = 26;
  final pts = <Offset>[];
  double j() => srnd(seed + pts.length * 1.7) * 3.4;
  for (var i = 0; i <= n; i++) {
    pts.add(Offset(i * 100 / n, j()));
  }
  for (var i = 1; i <= n; i++) {
    pts.add(Offset(100 - j(), i * 100 / n));
  }
  for (var i = n - 1; i >= 0; i--) {
    pts.add(Offset(i * 100 / n, 100 - j()));
  }
  for (var i = n - 1; i > 0; i--) {
    pts.add(Offset(j(), i * 100 / n));
  }
  final p = Path();
  for (var i = 0; i < pts.length; i++) {
    final o = Offset(pts[i].dx / 100 * s.width, pts[i].dy / 100 * s.height);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// 사진 모양으로 자르는 경로
Path shapePath(PhotoShape sh, Size s, int seed) => switch (sh) {
      PhotoShape.heart => heartPath(s),
      PhotoShape.star => starPath(s),
      PhotoShape.pixel => pixelHeartPath(s),
      PhotoShape.circle => Path()..addOval(Offset.zero & s),
      PhotoShape.torn || PhotoShape.tornFrame => tornPath(s, seed),
      PhotoShape.rect => Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(3))),
      PhotoShape.polaroid => Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(8))),
      PhotoShape.round => Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(22))),
    };

class ShapeClipper extends CustomClipper<Path> {
  const ShapeClipper(this.shape, this.seed);
  final PhotoShape shape;
  final int seed;
  @override
  Path getClip(Size size) => shapePath(shape, size, seed);
  @override
  bool shouldReclip(ShapeClipper old) => old.shape != shape || old.seed != seed;
}

/// 구겨진 종이: 밝고 어두운 면이 엇갈리는 주름
class CrumplePainter extends CustomPainter {
  CrumplePainter(this.seed);
  final int seed;
  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[for (var i = 0; i < 14; i++) Offset(srnd(seed + i * 3.1) * size.width, srnd(seed + i * 5.7) * size.height)];
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 3) % pts.length], c = pts[(i + 7) % pts.length];
      final light = i.isEven;
      canvas.drawPath(
          Path()
            ..moveTo(a.dx, a.dy)
            ..lineTo(b.dx, b.dy)
            ..lineTo(c.dx, c.dy)
            ..close(),
          Paint()..color = (light ? Colors.white : Colors.black).withValues(alpha: light ? .10 : .08));
      canvas.drawLine(
          a,
          b,
          Paint()
            ..color = Colors.white.withValues(alpha: .25)
            ..strokeWidth = .7);
    }
  }

  @override
  bool shouldRepaint(CrumplePainter old) => old.seed != seed;
}

/// 기본 스티커(마스킹 테이프, 하트, 별, 픽셀 하트, 이모지)
class StickerPainter extends CustomPainter {
  StickerPainter(this.src);
  final String src;

  static Color colorOf(String src) {
    final i = src.indexOf('#');
    if (i < 0) return const Color(0xFFFF5A5F);
    return Color(int.parse('FF${src.substring(i + 1, i + 7)}', radix: 16));
  }

  static double aspectOf(String src) => src.startsWith('tape:') ? 4 : (src.startsWith('heart:') ? 32 / 29 : (src.startsWith('pixel:') ? 9 / 8 : 1));

  @override
  void paint(Canvas canvas, Size size) {
    final c = colorOf(src);
    if (src.startsWith('tape:')) {
      final k = size.width / 120;
      final p = Path()..moveTo(3 * k, 0);
      p.lineTo(117 * k, 0);
      for (var i = 1; i <= 6; i++) {
        p.lineTo((i.isOdd ? 113 : 117) * k, i * 5 * size.height / 30);
      }
      p.lineTo(3 * k, size.height);
      for (var i = 5; i >= 0; i--) {
        p.lineTo((i.isOdd ? 7 : 3) * k, i * 5 * size.height / 30);
      }
      p.close();
      canvas.drawPath(p, Paint()..color = c.withValues(alpha: .42));
      canvas.drawPath(
          p,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: .5), Colors.white.withValues(alpha: .08), Colors.black.withValues(alpha: .1)],
              stops: const [0, .45, 1],
            ).createShader(Offset.zero & size));
      return;
    }
    final path = src.startsWith('heart:')
        ? heartPath(size)
        : src.startsWith('star:')
            ? starPath(size)
            : pixelHeartPath(size);
    canvas.drawPath(path, Paint()..color = c);
  }

  @override
  bool shouldRepaint(StickerPainter old) => old.src != src;
}

/// 손글씨·그림 획 그리기. 지우개는 그 층에서 지운다(saveLayer 안에서 그린다).
class InkPainter extends CustomPainter {
  InkPainter(this.strokes, {this.revision = 0});
  final List<Stroke> strokes;
  final int revision;

  @override
  void paint(Canvas canvas, Size size) {
    // 판 밖까지 그린 획도 잘리지 않게 경계 없이 한 겹으로 묶는다(지우개가 이 겹 안에서만 지운다)
    canvas.saveLayer(null, Paint());
    for (var i = 0; i < strokes.length; i++) {
      paintStroke(canvas, strokes[i], i);
    }
    canvas.restore();
  }

  static void paintStroke(Canvas c, Stroke s, int idx) {
    final pts = s.points;
    if (pts.isEmpty) return;
    final w = s.width;
    Path line(Offset o) {
      final p = Path()..moveTo(pts.first.dx + o.dx, pts.first.dy + o.dy);
      if (pts.length == 1) p.lineTo(pts.first.dx + o.dx + .1, pts.first.dy + o.dy);
      for (final q in pts.skip(1)) {
        p.lineTo(q.dx + o.dx, q.dy + o.dy);
      }
      return p;
    }

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = s.color;
    switch (s.brush) {
      case Brush.eraser:
        c.drawPath(
            line(Offset.zero),
            paint
              ..blendMode = BlendMode.clear
              ..strokeWidth = w * 2.2);
      case Brush.marker:
        c.drawPath(
            line(Offset.zero),
            paint
              ..color = s.color.withValues(alpha: .4)
              ..strokeWidth = w * 3.2
              ..strokeCap = StrokeCap.butt);
      case Brush.pencil:
        paint
          ..strokeWidth = math.max(1, w * .5)
          ..color = s.color.withValues(alpha: .55);
        for (var j = 0; j < 3; j++) {
          c.drawPath(line(Offset((srnd(idx * 7 + j) - .5) * w * .6, (srnd(idx * 13 + j) - .5) * w * .6)), paint);
        }
      case Brush.crayon:
        final st = math.max(1.4, w * .22), d = math.max(1.4, w * .3);
        var n = 0;
        final dot = Paint();
        void at(Offset o) {
          for (var t = 0; t < 5; t++) {
            n++;
            final a = srnd(idx * 31 + n) * 6.283, r = math.sqrt(srnd(idx * 17 + n)) * w * .95;
            dot.color = s.color.withValues(alpha: .45 + .5 * srnd(n * 3 + idx));
            c.drawRect(Rect.fromLTWH(o.dx + math.cos(a) * r, o.dy + math.sin(a) * r, d, d), dot);
          }
        }

        var prev = pts.first;
        at(prev);
        for (final q in pts.skip(1)) {
          final m = math.max(1, ((q - prev).distance / st).ceil());
          for (var u = 1; u <= m; u++) {
            at(Offset.lerp(prev, q, u / m)!);
          }
          prev = q;
        }
      case Brush.pen:
        c.drawPath(line(Offset.zero), paint..strokeWidth = w);
    }
  }

  @override
  bool shouldRepaint(InkPainter old) => true;
}

/// 마크업 팔레트의 도구 그림(시안의 dpTool): 몸통 + 촉 + 굵기 숫자
class BrushToolPainter extends CustomPainter {
  BrushToolPainter(this.brush, this.color, this.size, {this.dark = false});
  final Brush brush;
  final Color color;
  final double size;
  final bool dark;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 40, s.height / 130);
    final body = Paint()..color = dark ? const Color(0xFF3A3A40) : const Color(0xFFF8F8FA);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = dark ? const Color(0xFF4A4A52) : const Color(0xFFE0E0E6);
    final ink = Paint()..color = color;
    void bodyAt(double x, double w, double y) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, 130), const Radius.circular(3));
      canvas.drawRRect(r, body);
      canvas.drawRRect(r, edge);
    }

    double numY = 90;
    switch (brush) {
      case Brush.pen:
        bodyAt(13, 14, 30);
        canvas.drawPath(Path()..moveTo(20, 4)..lineTo(25, 30)..lineTo(15, 30)..close(), ink);
        canvas.drawRect(const Rect.fromLTWH(13, 62, 14, 3), Paint()..color = const Color(0xFF2B2B30));
      case Brush.marker:
        bodyAt(10, 20, 24);
        canvas.drawPath(Path()..moveTo(12, 24)..lineTo(14, 10)..lineTo(26, 8)..lineTo(28, 24)..close(), ink);
        canvas.drawRect(const Rect.fromLTWH(10, 58, 20, 11), Paint()..color = const Color(0xFF2B2B30));
        numY = 94;
      case Brush.crayon:
        canvas.drawPath(Path()..moveTo(10, 24)..quadraticBezierTo(10, 5, 20, 5)..quadraticBezierTo(30, 5, 30, 24)..close(), ink);
        bodyAt(10, 20, 22);
        canvas.drawRect(const Rect.fromLTWH(10, 46, 20, 48), Paint()..color = color.withValues(alpha: .22));
        numY = 114;
      case Brush.pencil:
        bodyAt(13, 14, 34);
        canvas.drawPath(Path()..moveTo(20, 4)..lineTo(27, 34)..lineTo(13, 34)..close(), Paint()..color = const Color(0xFFEAD3B1));
        canvas.drawPath(Path()..moveTo(20, 4)..lineTo(22.6, 15)..lineTo(17.4, 15)..close(), ink);
        canvas.drawRect(const Rect.fromLTWH(13, 58, 14, 44), Paint()..color = color.withValues(alpha: .28));
        numY = 116;
      case Brush.eraser:
        canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(11, 4, 18, 32), const Radius.circular(6)), Paint()..color = const Color(0xFFEBA5A9));
        bodyAt(11, 18, 34);
    }
    if (brush != Brush.eraser) {
      final tp = TextPainter(
        text: TextSpan(text: '${(size / 24 * 100).round()}', style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w600, color: Color(0xFF9A9AA2))),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(20 - tp.width / 2, numY - tp.height));
    }
  }

  @override
  bool shouldRepaint(BrushToolPainter old) => old.brush != brush || old.color != color || old.size != size || old.dark != dark;
}
