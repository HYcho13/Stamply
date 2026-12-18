import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/lang.dart';
import '../state/app_settings.dart';

/// 여권 커버 제목 "{이름}의 여권"(영어: "{Name}'s Passport"). 이순신돋움체 Bold, 커버 한 줄에 들어간다.
class PassportTitle {
  PassportTitle._();

  static const fontFamily = 'YiSunShinDotum';

  /// 제목 한 줄에 쓸 수 있는 폭(글자 크기 배수). 커버에서 오른쪽 끝(.878)부터 왼쪽 여백(.1)까지 = .778w, 글자 .074w.
  static const maxEm = 10.4;

  static String text(String name, [AppLang? lang]) {
    final n = name.trim();
    final en = (lang ?? L10n.lang) == AppLang.en;
    if (n.isEmpty) return en ? 'Passport' : '여권';
    return en ? "$n's Passport" : '$n의 여권';
  }

  static TextStyle style(double size, {Paint? foreground}) =>
      TextStyle(fontFamily: fontFamily, fontSize: size, fontWeight: FontWeight.w700, height: 1, foreground: foreground);

  /// 제목 폭(글자 크기 배수)
  static double em(String title) {
    final tp = TextPainter(text: TextSpan(text: title, style: style(100)), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    final w = tp.width / 100;
    tp.dispose();
    return w;
  }

  /// 이 이름으로 만든 제목(지금 화면 언어)이 커버 한 줄에 들어가는지.
  /// 다른 언어로 바꿨을 때 넘치는 제목은 커버에서 글자를 조금 줄여 한 줄에 맞춘다.
  static bool fits(String name, [AppLang? lang]) => em(text(name, lang)) <= maxEm;
}

/// 이름 입력 제한: 여권 제목 한 줄을 넘는 글자는 더 받지 않는다.
class PassportNameFormatter extends TextInputFormatter {
  const PassportNameFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.text.length <= oldValue.text.length || PassportTitle.fits(newValue.text) ? newValue : oldValue;
}

/// 여권 커버 그림.
///
/// 클래식 커버는 참고 사진(사용자가 보낸 AI 생성 여권 사진)의 가죽을 그대로 쓴다: 고운 가죽결과
/// 왼쪽 아래의 눌러 찍은 소용돌이·점선 고리(assets/covers/leather.jpg, tool/passport_leather.ps1로 만든다).
/// 그 위에 금박으로 문장, 여권 글자, 오른쪽 아래 도장 아이콘을 사진과 같은 자리에 그린다.
/// 색이 다른 클래식 커버는 같은 가죽을 그 색으로 물들인다(밝기는 그대로).
class PassportCoverArt extends StatelessWidget {
  const PassportCoverArt({super.key, required this.cover, this.name});
  final PassportCover cover;

  /// 제목에 넣을 이름. 없으면 앱 설정의 이름.
  final String? name;

  /// 사진 가죽 + 금박으로 그리는 클래식 커버와 그 가죽 색(평균 색)
  static const classicTints = <String, Color>{
    'navy': Color(0xFF1E2A50),
    'wine': Color(0xFF5C1A2A),
    'forest': Color(0xFF1C4232),
    'plum': Color(0xFF3C2A5A),
    'teal': Color(0xFF164E58),
    'ink': Color(0xFF20242C),
  };

  static const leatherAsset = 'assets/covers/leather.jpg';

  /// 사진 가죽(네이비)의 평균 휘도(0~255)
  static const _navyLum = 42.0;

  /// 네이비 가죽을 [tint] 색으로 물들이는 행렬: 픽셀 휘도 × (목표 색 / 네이비 휘도)
  static List<double> tintMatrix(Color tint) {
    final t = [tint.r * 255, tint.g * 255, tint.b * 255];
    return [
      for (final c in t) ...[.2126 * c / _navyLum, .7152 * c / _navyLum, .0722 * c / _navyLum, 0, 0],
      0, 0, 0, 1, 0,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tint = classicTints[cover.id];
    if (tint == null) return Image.asset(cover.asset, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    Widget leather = Image.asset(leatherAsset, fit: BoxFit.fill, filterQuality: FilterQuality.medium);
    if (cover.id != 'navy') leather = ColorFiltered(colorFilter: ColorFilter.matrix(tintMatrix(tint)), child: leather);
    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        leather,
        const _FoilEmblem(),
        CustomPaint(painter: CoverFoilPainter(title: PassportTitle.text(name ?? AppScope.maybeOf(context)?.name ?? ''))),
      ]),
    );
  }
}

/// 오른쪽 위 문장: 선화 마스크(assets/covers/emblem.png, tool/passport_emblem.ps1로 만든다)에
/// 금박 그라데이션을 입히고, 아래로 살짝 눌린 그림자를 깐다.
class _FoilEmblem extends StatelessWidget {
  const _FoilEmblem();

  static const asset = 'assets/covers/emblem.png';

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      final side = CoverFoilPainter.emblemR * 2 * w;
      final rect = Rect.fromCenter(center: Offset(CoverFoilPainter.emblem.dx * w, CoverFoilPainter.emblem.dy * h), width: side, height: side);
      Widget mask(Color color) => Image.asset(asset, width: side, height: side, color: color, colorBlendMode: BlendMode.srcIn, filterQuality: FilterQuality.medium);
      // 선을 조금 굵게: 같은 선화를 둘레로 살짝 비켜 여러 번 겹쳐 그린다(문장 크기에 비례)
      final t = side * CoverFoilPainter.emblemThicken;
      Widget thick(Color color) => Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i < 8; i++) Transform.translate(offset: Offset(math.cos(i * math.pi / 4) * t, math.sin(i * math.pi / 4) * t), child: mask(color)),
            mask(color),
          ]);
      return Stack(children: [
        Positioned.fromRect(
          rect: rect.shift(Offset(0, side * .008)),
          child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: side * .006, sigmaY: side * .006), child: thick(Colors.black.withValues(alpha: .4))),
        ),
        Positioned.fromRect(
          rect: rect,
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => _goldGradient.createShader(r),
            child: thick(Colors.white),
          ),
        ),
      ]);
    });
  }
}

const _goldGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFF3DDA2), Color(0xFFD9B46A), Color(0xFFB98F45), Color(0xFFE6C886)],
  stops: [0, .45, .75, 1],
);

/// 금박 칠: 위가 밝고 아래로 깊어지는 금색
Paint _gold(Rect r, {double stroke = 0}) {
  final p = Paint()..shader = _goldGradient.createShader(r);
  if (stroke > 0) {
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
  }
  return p;
}

/// 눌러 찍은 금박 그림자(아래로 살짝)
Paint _press(double stroke, double w) => Paint()
  ..style = stroke > 0 ? PaintingStyle.stroke : PaintingStyle.fill
  ..strokeWidth = stroke
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = Colors.black.withValues(alpha: .38)
  ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * .0012);

/// 커버 금박: 문장(오른쪽 위), 여권 글자, 도장 아이콘(오른쪽 아래). 자리는 참고 사진과 같다(커버 폭·높이 비율).
class CoverFoilPainter extends CustomPainter {
  const CoverFoilPainter({required this.title});

  /// 제목("{이름}의 여권")
  final String title;

  /// 문장 바깥 고리 반지름(폭 비율). 예전 .132에서 10% 키웠다.
  static const emblemR = .132 * 1.1;

  /// 문장 중심(폭·높이 비율): 오른쪽 끝을 글자 오른쪽 끝(.878)에 맞춘다.
  /// 선화 이미지(emblem.png)는 선이 가운데에서 반지름의 .8까지만 있어서(둘레 여백) 그만큼으로 맞춘다.
  static const emblem = Offset(.878 - emblemR * .8, .19);

  /// 문장 선을 굵게 하는 정도(문장 크기 비율)
  static const emblemThicken = .0035;

  /// 도장 아이콘 중심과 폭(폭 비율)
  static const seal = Offset(.841, .9);
  static const sealW = .088;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    // 글자: 오른쪽 정렬(사진의 오른쪽 끝 .878)
    final right = .878 * w;
    // 제목: 이순신돋움체. 예전에 저장된 긴 이름이면 한 줄에 맞게 줄인다.
    final titleSize = .074 * w * math.min(1.0, PassportTitle.maxEm / PassportTitle.em(title));
    _text(canvas, title, right, .374 * h, titleSize, FontWeight.w700, 0, family: PassportTitle.fontFamily);
    _text(canvas, 'STAMPLY DIGITAL', right, .454 * h, .05 * w, FontWeight.w700, .02 * w * .05);
    _text(canvas, 'PASSPORT', right, .493 * h, .05 * w, FontWeight.w700, .02 * w * .05);
    // 도장 아이콘
    final cw = sealW * w;
    canvas.save();
    canvas.translate(seal.dx * w - cw / 2, seal.dy * h - cw * SealMarkPainter.gridH / SealMarkPainter.gridW / 2);
    SealMarkPainter.draw(canvas, cw);
    canvas.restore();
  }

  void _text(Canvas canvas, String s, double right, double cy, double size, FontWeight weight, double spacing, {String? family}) {
    TextPainter tp(Paint fg) => TextPainter(
          text: TextSpan(text: s, style: TextStyle(fontFamily: family, fontSize: size, fontWeight: weight, letterSpacing: spacing, height: 1, foreground: fg)),
          textDirection: TextDirection.ltr,
        )..layout();
    final probe = tp(Paint());
    final at = Offset(right - probe.width, cy - probe.height / 2);
    final shadow = tp(Paint()
      ..color = Colors.black.withValues(alpha: .38)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .02));
    shadow.paint(canvas, at + Offset(0, size * .03));
    tp(_gold(at & probe.size)).paint(canvas, at);
  }


  @override
  bool shouldRepaint(CoverFoilPainter old) => old.title != title;
}

/// 금박 선으로 그린 도장 아이콘: 둥근 손잡이, 곧은 목, 둥근 몸통, 그 아래 찍힌 자국 한 줄.
/// 24×28 격자 기준.
class SealMarkPainter extends CustomPainter {
  const SealMarkPainter();

  static const gridW = 24.0, gridH = 28.0;

  static Path shape() {
    // 단순한 도장: 둥근 손잡이, 곧은 목, 둥근 몸통, 찍힌 자국 한 줄
    final p = Path()
      ..addOval(Rect.fromCircle(center: const Offset(12, 6), radius: 4))
      ..moveTo(10.4, 10)
      ..lineTo(10.4, 14.5)
      ..moveTo(13.6, 10)
      ..lineTo(13.6, 14.5)
      ..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(3.5, 14.5, 20.5, 21.5), const Radius.circular(2.4)))
      ..moveTo(3.5, 25.5)
      ..lineTo(20.5, 25.5);
    return p;
  }

  /// [width] 폭에 맞춰 그린다(높이는 폭 × 28/24)
  static void draw(Canvas canvas, double width) {
    canvas.save();
    final k = width / gridW;
    canvas.scale(k, k);
    final s = shape();
    // 조금 굵은 금박 선
    const sw = 1.35;
    canvas.drawPath(s.shift(const Offset(0, .5)), _press(sw, gridW));
    canvas.drawPath(s, _gold(const Rect.fromLTWH(0, 0, gridW, gridH), stroke: sw));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size.width);

  @override
  bool shouldRepaint(SealMarkPainter old) => false;
}
