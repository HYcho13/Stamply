import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/widgets/look.dart';

void main() {
  group('포인트 색이 배경 밝기에 맞춰 바뀐다', () {
    test('어두운 배경에선 어두운 색이 밝아진다', () {
      final blue = TripLook.adaptAccent(const Color(0xFF007AFF), dark: true);
      expect(HSLColor.fromColor(blue).lightness, greaterThanOrEqualTo(.6));
      expect(HSLColor.fromColor(blue).hue, closeTo(HSLColor.fromColor(const Color(0xFF007AFF)).hue, 1));
    });

    test('밝은 배경에선 노랑처럼 밝은 색을 조금 누른다', () {
      const yellow = Color(0xFFFFCC00);
      expect(TripLook.adaptAccent(yellow, dark: false).computeLuminance(), lessThan(yellow.computeLuminance()));
    });

    test('밝은 배경의 보통 색은 그대로', () {
      const red = Color(0xFFFF3B30);
      expect(TripLook.adaptAccent(red, dark: false), red);
    });

    test('고른 색이 없으면 밝은 배경은 검정, 어두운 배경은 흰색', () {
      final light = TripLook(theme: TabTheme(), child: const SizedBox());
      final dark = TripLook(theme: TabTheme(mode: BgMode.color, color: const Color(0xFF1C1C1E)), child: const SizedBox());
      expect(light.accent, TripLook.ink);
      expect(dark.accent, const Color(0xFFF5F5F7));
    });
  });

  group('바이브런시 글자 색', () {
    test('어두운 배경 위 글자는 밝고, 밝은 배경 위 글자는 어둡다', () {
      expect(TripLook.vibrantInk(const Color(0xFF24324A), dark: true).computeLuminance(), greaterThan(.8));
      expect(TripLook.vibrantInk(const Color(0xFFF6F1E9), dark: false).computeLuminance(), lessThan(.03));
    });

    test('배경의 색조를 조금 머금는다', () {
      final ink = TripLook.vibrantInk(const Color(0xFF24324A), dark: true);
      expect(HSLColor.fromColor(ink).saturation, greaterThan(0));
      expect(HSLColor.fromColor(ink).hue, closeTo(HSLColor.fromColor(const Color(0xFF24324A)).hue, 2));
    });
  });
}
