import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// 시안의 유리 필터(backdrop-filter: blur(..) saturate(170%)): 뒤를 흐리게 하면서 색을 더 선명하게.
ImageFilter glassFilter(double blur, {double saturate = 1.7}) {
  final s = saturate;
  final m = <double>[
    .213 + .787 * s, .715 - .715 * s, .072 - .072 * s, 0, 0,
    .213 - .213 * s, .715 + .285 * s, .072 - .072 * s, 0, 0,
    .213 - .213 * s, .715 - .715 * s, .072 + .928 * s, 0, 0,
    0, 0, 0, 1, 0,
  ];
  return ImageFilter.compose(outer: ImageFilter.blur(sigmaX: blur, sigmaY: blur), inner: ColorFilter.matrix(m));
}

/// 글래스모피즘(시안의 --glass, --glass-sh): 흐림 + 채도, 평평한 반투명 바탕,
/// 바깥 머리카락 테두리(.5px)와 윗면 안쪽 빛줄(inset 0 1px 0 흰색).
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 20,
    this.opacity = .62,
    this.blur = 18,
    this.padding = EdgeInsets.zero,
    this.tint = Colors.white,
    this.borderColor,
    this.borderWidth = .5,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final double opacity;
  final double blur;
  final EdgeInsetsGeometry padding;
  final Color tint;
  final Color? borderColor;
  final double borderWidth;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    final darkTint = tint.computeLuminance() < .3;
    // 그림자는 판 바깥에만(반투명 판 아래로 비치지 않게, CSS box-shadow처럼)
    return CustomPaint(
      painter: shadow
          ? OuterShadowPainter(radius: radius, shadows: [
              BoxShadow(color: Colors.black.withValues(alpha: darkTint ? .25 : .03), blurRadius: 1, offset: const Offset(0, 1)),
              // 어두운 판의 큰 그림자는 어두운 바탕에 검은 덩어리로 보여서 그리지 않는다
              if (!darkTint) BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 32, offset: const Offset(0, 14), spreadRadius: -16),
            ])
          : null,
      child: ClipRRect(
        borderRadius: r,
        // blur 0: 흐림 없이 판만(지도 같은 플랫폼 뷰 위에서는 흐림이 먹지 않고 매 프레임 비용만 든다)
        child: _MaybeBlur(
          blur: blur,
          child: CustomPaint(
            foregroundPainter: GlassEdgePainter(
              radius: radius,
              ring: borderColor ?? (darkTint ? Colors.white.withValues(alpha: .12) : Colors.black.withValues(alpha: .07)),
              ringWidth: borderWidth,
              highlight: Colors.white.withValues(alpha: darkTint ? .08 : .85),
            ),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(borderRadius: r, color: tint.withValues(alpha: opacity)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _MaybeBlur extends StatelessWidget {
  const _MaybeBlur({required this.blur, required this.child});
  final double blur;
  final Widget child;
  @override
  Widget build(BuildContext context) => blur <= 0 ? child : BackdropFilter(filter: glassFilter(blur), child: child);
}

/// 유리판 가장자리: 머리카락 테두리 + 윗면 안쪽 1px 빛줄(CSS inset 0 1px 0)
class GlassEdgePainter extends CustomPainter {
  GlassEdgePainter({required this.radius, required this.ring, required this.highlight, this.ringWidth = .5});
  final double radius, ringWidth;
  final Color ring, highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    if (ringWidth > 0) {
      canvas.drawRRect(
        box.deflate(ringWidth / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ringWidth
          ..color = ring,
      );
    }
    // 윗변을 따라 흰 빛줄: 위에서 1px 내려간 곡선만 보이게 위쪽 띠로 자른다
    canvas.save();
    canvas.clipRRect(box);
    final h = math.min(radius, size.height / 2) + 1;
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, h));
    canvas.drawRRect(
      box.shift(const Offset(0, 1)).inflate(.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [highlight, highlight.withValues(alpha: 0)], stops: const [.0, 1]).createShader(Rect.fromLTWH(0, 0, size.width, h)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(GlassEdgePainter old) => old.radius != radius || old.ring != ring || old.highlight != highlight || old.ringWidth != ringWidth;
}

/// CSS box-shadow처럼 상자 바깥에만 그림자를 그린다. 반투명 판 아래로 그림자가 비치지 않는다.
class OuterShadowPainter extends CustomPainter {
  OuterShadowPainter({required this.radius, required this.shadows});
  final double radius;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    final box = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, Path()..addRect((Offset.zero & size).inflate(200)), Path()..addRRect(box)));
    for (final s in shadows) {
      final r = box.shift(s.offset).inflate(s.spreadRadius);
      canvas.drawRRect(r, s.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(OuterShadowPainter old) => old.radius != radius || old.shadows != shadows;
}

/// 리퀴드 글래스 구슬: 색 유리 알 위에 윗면 빛과 아래 굴절 빛, 얇은 흰 테두리.
class LiquidGlassDot extends StatelessWidget {
  const LiquidGlassDot({super.key, required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: .88),
        border: Border.all(color: Colors.white.withValues(alpha: .7), width: .8),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-.35, -.55),
            radius: .9,
            colors: [Colors.white.withValues(alpha: .62), Colors.white.withValues(alpha: .08), Colors.transparent, Colors.white.withValues(alpha: .28)],
            stops: const [0, .38, .72, 1],
          ),
        ),
      ),
    );
  }
}

