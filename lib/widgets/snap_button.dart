import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 스냅 단추 금속 색. 빛을 받는 쪽부터 가장 어두운 쪽까지 다섯 단계.
class SnapMetal {
  const SnapMetal(this.hi, this.light, this.mid, this.dark, this.deep);
  final Color hi, light, mid, dark, deep;

  /// 금색(황동)
  static const brass = SnapMetal(Color(0xFFFFF6D8), Color(0xFFF1D592), Color(0xFFC9A055), Color(0xFF8C6A2C), Color(0xFF4A3412));

  /// 건메탈
  static const gunmetal = SnapMetal(Color(0xFFF2F4F7), Color(0xFFA9AEB6), Color(0xFF666B74), Color(0xFF383B41), Color(0xFF17181B));

  /// 로즈골드
  static const roseGold = SnapMetal(Color(0xFFFFF0EA), Color(0xFFF2C9B8), Color(0xFFCB9483), Color(0xFF94604F), Color(0xFF55322A));
}

/// 스냅 단추 아랫부분(스터드). 톱니 무늬 테두리와 가운데 솟은 기둥.
class SnapStud extends StatelessWidget {
  const SnapStud({super.key, required this.metal});
  final SnapMetal metal;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: CustomPaint(painter: SnapStudPainter(metal), size: Size.infinite));
}

/// 왼쪽 위(빛) → 오른쪽 아래(그늘) 선형 그라데이션
Shader _diag(Rect r, List<Color> colors, List<double> stops, {bool reverse = false}) => LinearGradient(
      begin: reverse ? Alignment.bottomRight : Alignment.topLeft,
      end: reverse ? Alignment.topLeft : Alignment.bottomRight,
      colors: colors,
      stops: stops,
    ).createShader(r);

void _contactShadow(Canvas canvas, Offset c, double r) {
  // 넓고 옅은 그림자 + 가장자리에 붙은 진한 그림자
  canvas.drawCircle(
    c + Offset(r * .06, r * .16),
    r * 1.02,
    Paint()
      ..color = Colors.black.withValues(alpha: .22)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .22),
  );
  canvas.drawCircle(
    c + Offset(r * .02, r * .06),
    r * .99,
    Paint()
      ..color = Colors.black.withValues(alpha: .45)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .05),
  );
}

void _highlight(Canvas canvas, Offset at, double w, double h, double angle, double alpha, double blur) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.rotate(angle);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: w, height: h),
    Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
  canvas.restore();
}

class SnapStudPainter extends CustomPainter {
  SnapStudPainter(this.m);
  final SnapMetal m;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2;
    if (r <= 0) return;
    final c = size.center(Offset.zero);
    final box = Rect.fromCircle(center: c, radius: r);

    _contactShadow(canvas, c, r * .96);

    // 납작한 테두리판
    canvas.drawCircle(c, r, Paint()..shader = _diag(box, [m.light, m.mid, m.dark, m.deep], const [0, .35, .75, 1]));
    canvas.drawCircle(c, r * .9, Paint()..shader = _diag(Rect.fromCircle(center: c, radius: r * .9), [m.hi, m.light, m.mid, m.dark], const [0, .3, .7, 1]));

    // 톱니 무늬: 바퀴살처럼 번갈아 밝고 어두운 홈
    const n = 28;
    final ridge = Paint()
      ..strokeWidth = r * .07
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < n; i++) {
      final a = i / n * math.pi * 2;
      final d = Offset(math.cos(a), math.sin(a));
      // 빛 방향(왼쪽 위)을 향한 홈일수록 밝다
      final lit = (-(d.dx + d.dy) / math.sqrt2 + 1) / 2;
      ridge.color = Color.lerp(m.deep, m.hi, lit)!.withValues(alpha: .55);
      canvas.drawLine(c + d * (r * .6), c + d * (r * .84), ridge);
    }

    // 기둥 둘레 홈
    canvas.drawCircle(c, r * .54, Paint()..shader = _diag(Rect.fromCircle(center: c, radius: r * .54), [m.deep, m.dark, m.mid, m.light], const [0, .4, .8, 1]));

    // 가운데 솟은 기둥(돔)
    final post = r * .44;
    final postRect = Rect.fromCircle(center: c, radius: post);
    canvas.drawCircle(
      c + Offset(r * .03, r * .07),
      post,
      Paint()
        ..color = Colors.black.withValues(alpha: .45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .05),
    );
    canvas.drawCircle(
      c,
      post,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.45),
          radius: 1.1,
          colors: [m.hi, m.light, m.mid, m.deep],
          stops: const [0, .3, .7, 1],
        ).createShader(postRect),
    );
    // 기둥 끝의 둥근 턱
    canvas.drawCircle(
      c,
      post * .55,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .04
        ..shader = _diag(Rect.fromCircle(center: c, radius: post * .55), [m.dark.withValues(alpha: .6), m.hi.withValues(alpha: .7)], const [0, 1]),
    );
    _highlight(canvas, c + Offset(-post * .38, -post * .42), post * .55, post * .26, -math.pi / 4, .8, r * .03);

    canvas.drawCircle(
      c,
      r - r * .02,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .04
        ..color = m.deep.withValues(alpha: .6),
    );
  }

  @override
  bool shouldRepaint(SnapStudPainter old) => old.m != m;
}
