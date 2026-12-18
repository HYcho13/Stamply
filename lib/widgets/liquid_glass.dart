import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'motion.dart';

/// 리퀴드 글래스(iOS 26의 Liquid Glass 재질)의 색·광학 값.
///
/// 앱 테마(라이트·다크)에 [LiquidGlassTheme.light] / [LiquidGlassTheme.dark]가 들어 있고,
/// 여행 화면처럼 배경 밝기가 앱 테마와 다를 수 있는 곳은 [LiquidGlassContainer.dark]로 고른다.
@immutable
class LiquidGlassTheme extends ThemeExtension<LiquidGlassTheme> {
  const LiquidGlassTheme({
    required this.isDark,
    required this.tint,
    required this.tintOpacity,
    required this.blur,
    required this.saturation,
    required this.contrast,
    required this.lift,
    required this.rimStart,
    required this.rimEnd,
    required this.rimWidth,
    required this.innerGlow,
    required this.sheen,
    required this.refraction,
    required this.shadowColor,
    required this.shadowBlur,
    required this.shadowOffset,
    required this.radius,
    required this.fallback,
    required this.ink,
  });

  /// 어두운 유리인지(안쪽 글자·아이콘 색을 고를 때 쓴다)
  final bool isDark;

  /// 유리판 바탕색과 불투명도. 위는 조금 진하고 아래로 옅어진다(±[_tintSpread]).
  final Color tint;
  final double tintOpacity;

  /// 뒤 배경 흐림(시그마)
  final double blur;

  /// 비치는 배경의 채도·대비 보정(Vibrancy). 1이면 그대로.
  final double saturation, contrast;

  /// 비치는 배경을 밝히거나(+) 어둡게(-) 하는 양(0~1). 글자가 묻히지 않게 한다.
  final double lift;

  /// 스페큘러 테두리: 왼쪽 위 [rimStart]에서 오른쪽 아래 [rimEnd]로 옅어진다.
  final Color rimStart, rimEnd;
  final double rimWidth;

  /// 테두리 안쪽으로 번지는 빛(두꺼운 유리 가장자리의 굴절 띠) 세기 0~1
  final double innerGlow;

  /// 윗면 광택 세기 0~1
  final double sheen;

  /// 가장자리 색수차(청록·자홍 번짐) 세기 0~1. 0이면 그리지 않는다.
  final double refraction;

  /// 판 바깥 그림자
  final Color shadowColor;
  final double shadowBlur, shadowOffset;

  /// 기본 둥글기
  final double radius;

  /// 모션 줄이기·고대비일 때 쓰는 불투명한 바탕
  final Color fallback;

  /// 판 위 글자·아이콘 기본색
  final Color ink;

  static const _tintSpread = .06;

  /// 라이트: 맑고 투명한 크리스탈. 흰 바탕 55%, 흰 테두리 .8→.2, 쿨그레이 블루 그림자(.08, 24).
  static const light = LiquidGlassTheme(
    isDark: false,
    tint: Color(0xFFFFFFFF),
    tintOpacity: .55,
    blur: 18,
    saturation: 1.8,
    contrast: .92,
    lift: .04,
    rimStart: Color(0xCCFFFFFF),
    rimEnd: Color(0x33FFFFFF),
    rimWidth: 1.2,
    innerGlow: .55,
    sheen: .5,
    refraction: .35,
    shadowColor: Color(0x14385078),
    shadowBlur: 24,
    shadowOffset: 8,
    radius: 28,
    fallback: Color(0xFFF7F7FA),
    ink: Color(0xFF1D1D1F),
  );

  /// 다크: 깊고 매끄러운 스모키 글래스. 차콜 45%, 안쪽 발광 테두리 .35→.05, 깊은 그림자(.45, 30).
  static const dark = LiquidGlassTheme(
    isDark: true,
    tint: Color(0xFF1C1C1E),
    tintOpacity: .45,
    blur: 22,
    saturation: 1.5,
    contrast: 1,
    lift: -.02,
    rimStart: Color(0x59FFFFFF),
    rimEnd: Color(0x0DFFFFFF),
    rimWidth: 1.2,
    innerGlow: .8,
    sheen: .18,
    refraction: .5,
    shadowColor: Color(0x73000000),
    shadowBlur: 30,
    shadowOffset: 10,
    radius: 28,
    fallback: Color(0xFF2C2C2E),
    ink: Color(0xFFF5F5F7),
  );

  /// 앱 테마의 값. [dark]를 주면 그 밝기의 값(테마에 그 밝기가 없으면 기본 프리셋).
  static LiquidGlassTheme of(BuildContext context, {bool? dark}) {
    final ext = Theme.of(context).extension<LiquidGlassTheme>();
    if (dark == null) return ext ?? (Theme.of(context).brightness == Brightness.dark ? LiquidGlassTheme.dark : light);
    if (ext != null && ext.isDark == dark) return ext;
    return dark ? LiquidGlassTheme.dark : light;
  }

  /// 비치는 배경에 거는 필터: 흐림 + 채도·대비·밝기 보정
  ImageFilter filter({double blurScale = 1}) {
    final s = saturation, c = contrast;
    // 채도 행렬(Rec.709 휘도)에 대비를 곱하고, 대비 중심(128)과 밝기 보정을 더한다
    final sat = <List<double>>[
      [.2126 + .7874 * s, .7152 - .7152 * s, .0722 - .0722 * s],
      [.2126 - .2126 * s, .7152 + .2848 * s, .0722 - .0722 * s],
      [.2126 - .2126 * s, .7152 - .7152 * s, .0722 + .9278 * s],
    ];
    final off = (1 - c) * 127.5 + lift * 255;
    final m = <double>[
      for (final row in sat) ...[row[0] * c, row[1] * c, row[2] * c, 0, off],
      0, 0, 0, 1, 0,
    ];
    final b = blur * blurScale;
    return ImageFilter.compose(outer: ImageFilter.blur(sigmaX: b, sigmaY: b, tileMode: TileMode.mirror), inner: ColorFilter.matrix(m));
  }

  @override
  LiquidGlassTheme copyWith({
    bool? isDark,
    Color? tint,
    double? tintOpacity,
    double? blur,
    double? saturation,
    double? contrast,
    double? lift,
    Color? rimStart,
    Color? rimEnd,
    double? rimWidth,
    double? innerGlow,
    double? sheen,
    double? refraction,
    Color? shadowColor,
    double? shadowBlur,
    double? shadowOffset,
    double? radius,
    Color? fallback,
    Color? ink,
  }) =>
      LiquidGlassTheme(
        isDark: isDark ?? this.isDark,
        tint: tint ?? this.tint,
        tintOpacity: tintOpacity ?? this.tintOpacity,
        blur: blur ?? this.blur,
        saturation: saturation ?? this.saturation,
        contrast: contrast ?? this.contrast,
        lift: lift ?? this.lift,
        rimStart: rimStart ?? this.rimStart,
        rimEnd: rimEnd ?? this.rimEnd,
        rimWidth: rimWidth ?? this.rimWidth,
        innerGlow: innerGlow ?? this.innerGlow,
        sheen: sheen ?? this.sheen,
        refraction: refraction ?? this.refraction,
        shadowColor: shadowColor ?? this.shadowColor,
        shadowBlur: shadowBlur ?? this.shadowBlur,
        shadowOffset: shadowOffset ?? this.shadowOffset,
        radius: radius ?? this.radius,
        fallback: fallback ?? this.fallback,
        ink: ink ?? this.ink,
      );

  @override
  LiquidGlassTheme lerp(LiquidGlassTheme? other, double t) {
    if (other == null) return this;
    double d(double a, double b) => lerpDouble(a, b, t)!;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return LiquidGlassTheme(
      isDark: t < .5 ? isDark : other.isDark,
      tint: c(tint, other.tint),
      tintOpacity: d(tintOpacity, other.tintOpacity),
      blur: d(blur, other.blur),
      saturation: d(saturation, other.saturation),
      contrast: d(contrast, other.contrast),
      lift: d(lift, other.lift),
      rimStart: c(rimStart, other.rimStart),
      rimEnd: c(rimEnd, other.rimEnd),
      rimWidth: d(rimWidth, other.rimWidth),
      innerGlow: d(innerGlow, other.innerGlow),
      sheen: d(sheen, other.sheen),
      refraction: d(refraction, other.refraction),
      shadowColor: c(shadowColor, other.shadowColor),
      shadowBlur: d(shadowBlur, other.shadowBlur),
      shadowOffset: d(shadowOffset, other.shadowOffset),
      radius: d(radius, other.radius),
      fallback: c(fallback, other.fallback),
      ink: c(ink, other.ink),
    );
  }
}

/// 리퀴드 글래스 판. 상·하단 바, 떠 있는 단추, 팝업처럼 화면 위에 고정된 층에 쓴다.
///
/// 아래에서 위로 쌓는 층:
/// 1. 바깥 그림자: 판 바깥에만 그린다(반투명 판 아래로 비치지 않게).
/// 2. 배경 흐림 + 비브런시: 뒤를 흐리고 채도·대비를 보정해 글자가 묻히지 않게 한다.
/// 3. 바탕 틴트: 위가 조금 진하고 아래로 옅어져 두께가 느껴진다.
/// 4. 윗면 광택: 위쪽 절반에 맺히는 부드러운 빛.
/// 5. 안쪽 굴절 띠: 테두리 안쪽으로 번지는 빛(두꺼운 유리 가장자리에서 빛이 꺾이는 느낌).
/// 6. 색수차: 가장자리에 아주 옅은 청록·자홍 번짐(프리즘).
/// 7. 스페큘러 테두리: 왼쪽 위는 밝고 오른쪽 아래로 옅어지는 1.2px 그라데이션 선.
///
/// 누르면 물방울처럼 살짝 눌렸다가 스프링으로 튀어 돌아온다(가로는 조금, 세로는 더 눌린다).
/// 모션 줄이기(앱 설정)나 고대비가 켜져 있으면 흐림·투명 없이 불투명한 판으로 그리고 튀지 않는다.
class LiquidGlassContainer extends StatefulWidget {
  const LiquidGlassContainer({
    super.key,
    required this.child,
    this.radius,
    this.padding = EdgeInsets.zero,
    this.dark,
    this.tint,
    this.tintOpacity,
    this.shadow = true,
    this.onTap,
    this.reactive = true,
    this.pressDepth = .05,
  });

  final Widget child;

  /// 둥글기. 판의 짧은 변 절반보다 크면 알약·원이 된다(원은 아주 큰 값을 주면 된다).
  final double? radius;
  final EdgeInsetsGeometry padding;

  /// 어두운 유리를 쓸지. 비우면 앱 테마를 따른다.
  final bool? dark;

  /// 바탕색만 바꿀 때(예: 포인트 색 유리)
  final Color? tint;
  final double? tintOpacity;
  final bool shadow;

  /// 판 전체가 단추일 때
  final VoidCallback? onTap;

  /// 판 안 어디를 눌러도 판이 물방울처럼 반응할지(바처럼 안에 단추가 여러 개일 때도)
  final bool reactive;

  /// 눌렸을 때 줄어드는 정도(0.05 = 5%)
  final double pressDepth;

  @override
  State<LiquidGlassContainer> createState() => _LiquidGlassContainerState();
}

class _LiquidGlassContainerState extends State<LiquidGlassContainer> with SingleTickerProviderStateMixin {
  /// 0 = 놓임, 1 = 눌림. 스프링이라 0과 1을 살짝 넘나들며 출렁인다.
  late final _press = AnimationController.unbounded(vsync: this);

  /// 쫀득하게: 덜 감쇠된 스프링
  static const _spring = SpringDescription(mass: 1, stiffness: 520, damping: 17);

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _to(double target) {
    if (Motion.of(context)) return;
    _press.animateWith(SpringSimulation(_spring, _press.value, target, _press.velocity));
  }

  @override
  Widget build(BuildContext context) {
    final g = LiquidGlassTheme.of(context, dark: widget.dark);
    final solid = Motion.of(context) || MediaQuery.highContrastOf(context);
    final radius = widget.radius ?? g.radius;
    final tint = widget.tint ?? g.tint;
    final tintOpacity = widget.tintOpacity ?? g.tintOpacity;

    Widget content = DefaultTextStyle.merge(
      style: TextStyle(color: g.ink),
      child: IconTheme.merge(data: IconThemeData(color: g.ink), child: Padding(padding: widget.padding, child: widget.child)),
    );

    if (solid) {
      // 폴백: 흐림 없는 불투명한 판, 얇은 선 테두리
      final bg = widget.tint != null ? Color.alphaBlend(tint.withValues(alpha: .9), g.fallback) : g.fallback;
      content = CustomPaint(
        painter: _ShadowPainter(radius: radius, color: g.shadowColor, blur: g.shadowBlur * .6, dy: g.shadowOffset * .6, enabled: widget.shadow),
        child: ClipRRect(
          clipper: _RRectClipper(radius),
          child: CustomPaint(
            foregroundPainter: _RimPainter(radius: radius, start: g.isDark ? const Color(0x40FFFFFF) : const Color(0x1F000000), end: g.isDark ? const Color(0x40FFFFFF) : const Color(0x1F000000), width: 1, glow: 0, refraction: 0, dark: g.isDark),
            child: ColoredBox(color: bg, child: content),
          ),
        ),
      );
    } else {
      content = AnimatedBuilder(
        animation: _press,
        child: content,
        builder: (context, child) {
          final p = _press.value;
          // 눌리면 흐림이 조금 짙어지고 빛이 조금 밝아진다
          final glass = CustomPaint(
            painter: _ShadowPainter(radius: radius, color: g.shadowColor, blur: g.shadowBlur * (1 - .3 * p.clamp(0, 1)), dy: g.shadowOffset * (1 - .4 * p.clamp(0, 1)), enabled: widget.shadow),
            child: ClipRRect(
              clipper: _RRectClipper(radius),
              child: BackdropFilter(
                filter: g.filter(blurScale: 1 + .25 * p.clamp(0.0, 1.5)),
                child: CustomPaint(
                  painter: _BodyPainter(radius: radius, tint: tint, opacity: tintOpacity, sheen: g.sheen * (1 + .4 * p.clamp(0, 1)), dark: g.isDark),
                  foregroundPainter: _RimPainter(radius: radius, start: g.rimStart, end: g.rimEnd, width: g.rimWidth, glow: g.innerGlow, refraction: g.refraction, dark: g.isDark),
                  child: child,
                ),
              ),
            ),
          );
          final k = widget.pressDepth * p;
          return Transform(
            alignment: Alignment.center,
            // 물방울: 가로보다 세로가 더 눌린다
            transform: Matrix4.diagonal3Values(1 - k * .7, 1 - k * 1.2, 1),
            child: glass,
          );
        },
      );
    }

    content = RepaintBoundary(child: content);
    if (widget.reactive || widget.onTap != null) {
      content = Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _to(1),
        onPointerUp: (_) => _to(0),
        onPointerCancel: (_) => _to(0),
        child: content,
      );
    }
    if (widget.onTap != null) {
      content = GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onTap, child: content);
    }
    return content;
  }
}

RRect _rrect(Size size, double radius) => RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(math.min(radius, size.shortestSide / 2)));

class _RRectClipper extends CustomClipper<RRect> {
  _RRectClipper(this.radius);
  final double radius;
  @override
  RRect getClip(Size size) => _rrect(size, radius);
  @override
  bool shouldReclip(_RRectClipper old) => old.radius != radius;
}

/// 1. 판 바깥에만 지는 그림자
class _ShadowPainter extends CustomPainter {
  _ShadowPainter({required this.radius, required this.color, required this.blur, required this.dy, required this.enabled});
  final double radius, blur, dy;
  final Color color;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    if (!enabled || color.a == 0) return;
    final box = _rrect(size, radius);
    canvas.save();
    canvas.clipPath(Path.combine(PathOperation.difference, Path()..addRect((Offset.zero & size).inflate(blur * 2 + dy)), Path()..addRRect(box)));
    canvas.drawRRect(box.shift(Offset(0, dy)).deflate(blur * .15), Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2));
    // 가장자리에 붙는 짧은 그림자(판이 떠 있는 높이감)
    canvas.drawRRect(box.shift(const Offset(0, 1)), Paint()
      ..color = color.withValues(alpha: math.min(1, color.a * 1.6))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.radius != radius || old.color != color || old.blur != blur || old.dy != dy || old.enabled != enabled;
}

/// 3·4. 바탕 틴트와 윗면 광택
class _BodyPainter extends CustomPainter {
  _BodyPainter({required this.radius, required this.tint, required this.opacity, required this.sheen, required this.dark});
  final double radius, opacity, sheen;
  final Color tint;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final box = _rrect(size, radius);
    const s = LiquidGlassTheme._tintSpread;
    canvas.drawRRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint.withValues(alpha: (opacity + s).clamp(0, 1)), tint.withValues(alpha: (opacity - s).clamp(0, 1))],
        ).createShader(rect),
    );
    if (sheen > 0) {
      // 위쪽 절반에 맺히는 빛: 왼쪽 위가 가장 밝다
      final top = Rect.fromLTWH(0, 0, size.width, size.height * .55);
      canvas.save();
      canvas.clipRRect(box);
      canvas.drawRect(
        top,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: (dark ? .22 : .38) * sheen), Colors.white.withValues(alpha: 0)],
          ).createShader(top),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => old.radius != radius || old.tint != tint || old.opacity != opacity || old.sheen != sheen || old.dark != dark;
}

/// 5·6·7. 안쪽 굴절 띠, 색수차, 스페큘러 테두리
class _RimPainter extends CustomPainter {
  _RimPainter({required this.radius, required this.start, required this.end, required this.width, required this.glow, required this.refraction, required this.dark});
  final double radius, width, glow, refraction;
  final Color start, end;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final box = _rrect(size, radius);
    final diag = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [start, end]);

    canvas.save();
    canvas.clipRRect(box);
    if (glow > 0) {
      // 안쪽 굴절 띠: 테두리를 따라 안으로 번지는 빛. 위가 밝고 아래는 옅다(빛은 위에서 온다).
      final band = math.min(8.0, size.shortestSide * .18);
      canvas.drawRRect(
        box.deflate(band * .35),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = band
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, band * .45)
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: (dark ? .16 : .3) * glow), Colors.white.withValues(alpha: (dark ? .03 : .08) * glow)],
          ).createShader(rect),
      );
    }
    if (refraction > 0) {
      // 색수차: 테두리 바로 안쪽에 청록(왼쪽 위)과 자홍(오른쪽 아래)이 아주 조금 어긋나 맺힌다
      final inner = box.deflate(width + .6);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .6);
      canvas.drawRRect(inner.shift(const Offset(-.5, -.5)), stroke..color = const Color(0xFF7FE9FF).withValues(alpha: .22 * refraction));
      canvas.drawRRect(inner.shift(const Offset(.5, .5)), stroke..color = const Color(0xFFFF8AD8).withValues(alpha: .16 * refraction));
    }
    canvas.restore();

    // 스페큘러 테두리
    canvas.drawRRect(
      box.deflate(width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = diag.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) =>
      old.radius != radius || old.start != start || old.end != end || old.width != width || old.glow != glow || old.refraction != refraction || old.dark != dark;
}
