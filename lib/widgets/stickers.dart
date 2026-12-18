import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/lang.dart';

/// 엽서 꾸미기 기본 세트. 이미지 파일 없이 코드로 그려서 어느 크기에서도 선명하다.
/// 레이어에는 [id]만 저장하므로, 한 번 내보낸 id는 이름을 바꾸지 않는다.
class StickerDef {
  const StickerDef(this.id, this._ko, this.aspect, this.builder, {String? en}) : _en = en;
  final String id;
  final String _ko;
  final String? _en;

  /// 화면 언어에 맞는 이름
  String get label => tr(_ko, _en ?? _ko);
  final double aspect; // 가로 / 세로
  final Widget Function() builder;
}

final stickers = <StickerDef>[
  StickerDef('tape_pink', '분홍 테이프', en: 'Pink tape', 3.4, () => const _Tape(color: Color(0xFFF7B9C4))),
  StickerDef('tape_mint', '민트 테이프', en: 'Mint tape', 3.4, () => const _Tape(color: Color(0xFFA8DCCB))),
  StickerDef('tape_yellow', '노랑 테이프', en: 'Yellow tape', 3.4, () => const _Tape(color: Color(0xFFF8DE7E))),
  StickerDef('tape_grid', '모눈 테이프', en: 'Grid tape', 3.4, () => const _Tape(color: Color(0xFFE9E4D8), grid: true)),
  StickerDef('stamp', '소인', en: 'Postmark', 1, () => const _Postmark()),
  StickerDef('heart', '하트', en: 'Heart', 1, () => const _IconSticker(Icons.favorite_rounded, Color(0xFFFF4D6A))),
  StickerDef('star', '별', en: 'Star', 1, () => const _IconSticker(Icons.star_rounded, Color(0xFFFFC83D))),
  StickerDef('sparkle', '반짝', en: 'Sparkle', 1, () => const _IconSticker(Icons.auto_awesome, Color(0xFF8E7CF0))),
  StickerDef('plane', '비행기', en: 'Plane', 1, () => const _IconSticker(Icons.flight_rounded, Color(0xFF3A8DFF))),
  StickerDef('sun', '해', en: 'Sun', 1, () => const _IconSticker(Icons.wb_sunny_rounded, Color(0xFFFF9F1C))),
  StickerDef('flower', '꽃', en: 'Flower', 1, () => const _IconSticker(Icons.local_florist_rounded, Color(0xFFEF6FA0))),
  StickerDef('snow', '눈송이', en: 'Snowflake', 1, () => const _IconSticker(Icons.ac_unit_rounded, Color(0xFF6CC3F0))),
];

StickerDef stickerById(String id) => stickers.firstWhere((s) => s.id == id, orElse: () => stickers.first);

/// 반투명 종이 테이프. 양 끝은 손으로 찢은 듯한 톱니.
class _Tape extends StatelessWidget {
  const _Tape({required this.color, this.grid = false});
  final Color color;
  final bool grid;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _TapePainter(color, grid), child: const SizedBox.expand());
}

class _TapePainter extends CustomPainter {
  _TapePainter(this.color, this.grid);
  final Color color;
  final bool grid;

  @override
  void paint(Canvas canvas, Size s) {
    final teeth = 6, tw = s.height / teeth, depth = s.height * .09;
    final path = Path()..moveTo(depth, 0);
    path.lineTo(s.width - depth, 0);
    for (var i = 0; i < teeth; i++) {
      path.lineTo(s.width - (i.isEven ? 0 : depth), tw * (i + 1));
    }
    path.lineTo(depth, s.height);
    for (var i = teeth - 1; i >= 0; i--) {
      path.lineTo(i.isEven ? 0 : depth, tw * i);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: .82));
    if (grid) {
      canvas.save();
      canvas.clipPath(path);
      final g = Paint()
        ..color = const Color(0xFFB9AE95).withValues(alpha: .55)
        ..strokeWidth = math.max(.5, s.height * .02);
      final step = s.height / 4;
      for (var x = step; x < s.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, s.height), g);
      }
      for (var y = step; y < s.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(s.width, y), g);
      }
      canvas.restore();
    }
    // 위아래 가장자리에 살짝 빛
    canvas.drawRect(Rect.fromLTWH(depth, 0, s.width - depth * 2, s.height * .12), Paint()..color = Colors.white.withValues(alpha: .25));
  }

  @override
  bool shouldRepaint(_TapePainter o) => o.color != color || o.grid != grid;
}

/// 둥근 소인
class _Postmark extends StatelessWidget {
  const _Postmark();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _PostmarkPainter(), child: const SizedBox.expand());
}

class _PostmarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.shortestSide / 2;
    const ink = Color(0xFF3B4A6B);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..color = ink.withValues(alpha: .8);
    canvas.drawCircle(c, r * .94, p..strokeWidth = r * .06);
    canvas.drawCircle(c, r * .72, p..strokeWidth = r * .035);
    final tp = TextPainter(
      text: TextSpan(text: 'STAMPLY', style: TextStyle(color: ink.withValues(alpha: .85), fontSize: r * .26, fontWeight: FontWeight.w800, letterSpacing: r * .02)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    // 물결 소인줄
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * .04
      ..color = ink.withValues(alpha: .55);
    for (final dy in [-.42, .42]) {
      final path = Path()..moveTo(c.dx - r * .5, c.dy + r * dy);
      for (var i = 0; i < 4; i++) {
        final x0 = c.dx - r * .5 + i * r * .25;
        path.quadraticBezierTo(x0 + r * .0625, c.dy + r * dy + (i.isEven ? -1 : 1) * r * .06, x0 + r * .125, c.dy + r * dy);
        path.quadraticBezierTo(x0 + r * .1875, c.dy + r * dy + (i.isEven ? 1 : -1) * r * .06, x0 + r * .25, c.dy + r * dy);
      }
      canvas.drawPath(path, wave);
    }
  }

  @override
  bool shouldRepaint(_PostmarkPainter oldDelegate) => false;
}

/// 흰 테두리를 두른 아이콘 스티커
class _IconSticker extends StatelessWidget {
  const _IconSticker(this.icon, this.color);
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final s = c.biggest.shortestSide;
        return Center(
          child: Stack(alignment: Alignment.center, children: [
            Icon(icon, size: s, color: Colors.white, shadows: [Shadow(color: Colors.black.withValues(alpha: .18), blurRadius: s * .08, offset: Offset(0, s * .03))]),
            Icon(icon, size: s * .8, color: color),
          ]),
        );
      });
}
