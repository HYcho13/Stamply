import 'package:flutter/material.dart';

import '../models/models.dart';

/// 지금 탭의 꾸미기(포인트 색, 어두운 배경 여부)를 아래 위젯들에 전달한다.
/// [appDark]는 앱 다크 모드. 기본 배경일 때만 배경이 어두워진다.
class TripLook extends InheritedWidget {
  const TripLook({super.key, required this.theme, this.appDark = false, required super.child});
  final TabTheme theme;
  final bool appDark;

  /// 포인트 색. 고른 색이 없으면 밝은 배경에선 검정, 어두운 배경에선 흰색이고,
  /// 고른 색은 배경 밝기에 맞춰 명암만 자동으로 바뀐다(리퀴드 글래스처럼 주변에 적응).
  Color get accent => theme.accent == null ? (dark ? const Color(0xFFF5F5F7) : ink) : adaptAccent(theme.accent!, dark: dark);
  Color get onAccent => accent.computeLuminance() > .45 ? const Color(0xFF1D1D1F) : Colors.white;
  bool get dark => theme.isDark || (theme.mode == BgMode.none && appDark);
  static const ink = Color(0xFF1D1D1F);
  static const ink2 = Color(0xFF55555B);
  static const ink3 = Color(0xFF7C7C82);

  /// 배경 위에 바로 놓이는 글자 색(바이브런시): 흑백 대신 배경의 색조를 살짝 머금은
  /// 아주 어두운 색/아주 밝은 색이라 글자가 배경에 녹아들면서도 잘 읽힌다.
  Color get onBg => vibrantInk(backdropTone(theme, dark: dark), dark: dark);
  Color get onBgSoft => onBg.withValues(alpha: dark ? .78 : .74);

  /// 배경을 대표하는 색(색상 배경은 그 색, 그라데이션은 가운데 색, 나머지는 중립 회색)
  static Color backdropTone(TabTheme t, {required bool dark}) {
    if (t.mode == BgMode.color) {
      final cs = t.hasGradient ? t.gradientColors : [t.color];
      return cs.length == 1 ? cs.first : Color.lerp(cs.first, cs.last, .5)!;
    }
    return dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F5);
  }

  /// 배경색 [bg]의 색조를 조금(채도 최대 30%) 남긴 글자 색. 어두운 배경이면 밝기 95%, 밝으면 12%.
  static Color vibrantInk(Color bg, {required bool dark}) {
    final h = HSLColor.fromColor(bg);
    final sat = h.saturation.clamp(0.0, .3);
    return HSLColor.fromAHSL(1, h.hue, sat * (dark ? .6 : 1), dark ? .95 : .12).toColor();
  }

  /// 고른 포인트 색을 배경에 맞춘다: 어두운 배경에선 밝게(밝기 60% 이상),
  /// 밝은 배경에서 너무 밝은 색(노랑 등)은 조금 눌러서 흰 바탕 위에서도 보이게.
  static Color adaptAccent(Color c, {required bool dark}) {
    final h = HSLColor.fromColor(c);
    if (dark) return h.lightness < .6 ? h.withLightness(.6 + (h.lightness * .1)).toColor() : c;
    if (c.computeLuminance() > .5 && h.saturation > .2) return h.withLightness((h.lightness * .82).clamp(0.0, 1.0)).toColor();
    return c;
  }

  /// 리퀴드 글래스 글자: 배경 쪽으로 부드럽게 번지는 그림자와 윗면의 얇은 빛
  TextStyle glass(TextStyle s) => s.copyWith(shadows: [
        Shadow(color: (dark ? Colors.black : Colors.white).withValues(alpha: dark ? .35 : .7), blurRadius: dark ? 10 : 8),
        Shadow(color: Colors.white.withValues(alpha: dark ? .22 : .55), offset: const Offset(0, -.6)),
        Shadow(color: Colors.black.withValues(alpha: dark ? .3 : .08), offset: const Offset(0, .8), blurRadius: 1.2),
      ]);

  /// 유리 카드·버튼 바탕(어두운 배경에서는 어두운 유리)
  Color get glassTint => dark ? const Color(0xFF2A2A30) : Colors.white;
  Color get panelInk => dark ? const Color(0xFFF5F5F7) : ink;
  Color get panelInk2 => dark ? const Color(0xFFA1A1A8) : ink2;

  static TripLook of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TripLook>()!;

  /// 같은 꾸미기로 다른 위젯을 감싼다(시트·새 화면용)
  Widget wrap(Widget child) => TripLook(theme: theme, appDark: appDark, child: child);

  /// Hero가 날아가는 동안에는 Navigator 오버레이(TripLook 바깥)에서 그려지므로,
  /// 출발 화면의 꾸미기로 다시 감싸 준다. TripLook을 읽는 위젯의 Hero에 쓴다.
  static Widget heroShuttle(BuildContext flightContext, Animation<double> animation, HeroFlightDirection direction,
      BuildContext fromHeroContext, BuildContext toHeroContext) {
    final look = fromHeroContext.getInheritedWidgetOfExactType<TripLook>() ?? toHeroContext.getInheritedWidgetOfExactType<TripLook>();
    // 오버레이에는 Material도 없어 글자에 디버그 밑줄이 생기므로 함께 감싼다
    final child = Material(type: MaterialType.transparency, child: (toHeroContext.widget as Hero).child);
    return look == null ? child : look.wrap(child);
  }

  @override
  bool updateShouldNotify(TripLook old) => old.theme != theme || old.appDark != appDark || old.accent != accent || old.dark != dark;
}
