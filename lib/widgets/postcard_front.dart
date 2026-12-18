import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import 'media_view.dart';
import 'stickers.dart';

/// 엽서 앞면의 종이 색
const postcardPaper = Color(0xFFFCFBF8);

TextStyle postcardTextStyle(TextLayer l, double canvasWidth) => TextStyle(
      color: l.color,
      fontSize: canvasWidth * TextLayer.baseFontSize * l.scale,
      fontWeight: FontWeight.w600,
      height: 1.2,
      letterSpacing: -.2,
    );

/// 레이어 하나가 캔버스에서 차지하는 크기(회전 전). 그리기와 손가락 판정이 같은 계산을 쓴다.
Size layerSize(PostcardLayer l, Size canvas, Postcard card) {
  final w = canvas.width;
  switch (l) {
    case MediaLayer():
      final a = card.mediaOf(l.path)?.aspect ?? 1;
      final lw = w * MediaLayer.baseWidth * l.scale;
      return Size(lw, lw / a);
    case StickerLayer():
      final lw = w * StickerLayer.baseWidth * l.scale;
      return Size(lw, lw / stickerById(l.sticker).aspect);
    case TextLayer():
      final tp = TextPainter(text: TextSpan(text: l.text, style: postcardTextStyle(l, w)), textDirection: TextDirection.ltr, textAlign: TextAlign.center)
        ..layout(maxWidth: w * .9 * math.max(1, l.scale));
      return Size(tp.width + w * .02, tp.height);
    case StrokeLayer():
      return canvas;
  }
}

/// [p](캔버스 좌표)가 레이어 안에 있는지. 회전을 되돌려 사각형 안인지 본다. [slop]만큼 넉넉히.
bool layerContains(PostcardLayer l, Offset p, Size canvas, Postcard card, {double slop = 8}) {
  if (l is StrokeLayer) return false;
  final c = Offset(l.x * canvas.width, l.y * canvas.height);
  final s = layerSize(l, canvas, card);
  final d = p - c;
  final cos = math.cos(-l.rotation), sin = math.sin(-l.rotation);
  final local = Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos);
  return local.dx.abs() <= s.width / 2 + slop && local.dy.abs() <= s.height / 2 + slop;
}

/// 맨 위에 있는 레이어부터 찾는다
PostcardLayer? hitLayer(List<PostcardLayer> layers, Offset p, Size canvas, Postcard card) {
  for (final l in layers.reversed) {
    if (layerContains(l, p, canvas, card)) return l;
  }
  return null;
}

/// 엽서 앞면을 그린다. 편집기와 미리보기가 함께 쓴다.
class PostcardFront extends StatelessWidget {
  const PostcardFront({super.key, required this.card, required this.layers, this.selectedId, this.accent = const Color(0xFF1D1D1F), this.live = true});
  final Postcard card;
  final List<PostcardLayer> layers;
  final String? selectedId;
  final Color accent;

  /// false면 영상도 첫 화면만(작은 미리보기에서 영상 여러 개를 동시에 돌리지 않게)
  final bool live;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = c.biggest;
      return ClipRect(
        child: ColoredBox(
          color: postcardPaper,
          child: Stack(clipBehavior: Clip.none, children: [
            for (final l in layers) _layer(l, size),
          ]),
        ),
      );
    });
  }

  Widget _layer(PostcardLayer l, Size canvas) {
    if (l is StrokeLayer) {
      return Positioned.fill(key: ValueKey(l.id), child: IgnorePointer(child: CustomPaint(painter: StrokePainter([l]))));
    }
    final s = layerSize(l, canvas, card);
    final selected = l.id == selectedId;
    Widget child = switch (l) {
      MediaLayer() => _photo(l, s),
      StickerLayer() => stickerById(l.sticker).builder(),
      TextLayer() => Text(l.text, textAlign: TextAlign.center, style: postcardTextStyle(l, canvas.width)),
      StrokeLayer() => const SizedBox(),
    };
    if (selected) {
      child = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border.all(color: accent, width: 1.5), borderRadius: BorderRadius.circular(3)),
        child: child,
      );
    }
    return Positioned(
      key: ValueKey(l.id),
      left: l.x * canvas.width - s.width / 2,
      top: l.y * canvas.height - s.height / 2,
      width: s.width,
      height: s.height,
      child: Transform.rotate(angle: l.rotation, child: child),
    );
  }

  Widget _photo(MediaLayer l, Size s) {
    final m = card.mediaOf(l.path);
    final border = math.max(2.0, s.width * .035);
    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.white, boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: border * 2.5, offset: Offset(0, border * .8)),
      ]),
      child: Padding(
        padding: EdgeInsets.all(border),
        child: m == null ? const ColoredBox(color: Color(0xFFE5E5EA)) : MediaView(m, still: !live),
      ),
    );
  }
}

/// 펜 획. 점 사이를 부드러운 곡선으로 잇는다.
class StrokePainter extends CustomPainter {
  StrokePainter(this.strokes);
  final List<StrokeLayer> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final paint = Paint()
        ..color = s.color
        ..strokeWidth = s.width * size.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final pts = [for (final p in s.points) Offset(p.dx * size.width, p.dy * size.height)];
      if (pts.isEmpty) continue;
      if (pts.length == 1) {
        canvas.drawCircle(pts.first, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(StrokePainter o) => true;
}
