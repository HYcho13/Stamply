import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stamply/state/app_settings.dart';
import 'package:stamply/widgets/motion.dart';

void main() {
  tearDown(() => Motion.reduce = false);

  group('모션 줄이기 설정', () {
    test('직접 고르기 전에는 기기 설정을 따른다', () {
      final s = AppSettings(null);
      expect(s.reduceMotion, isNull);
      expect(s.reducesMotion(true), isTrue);
      expect(s.reducesMotion(false), isFalse);
    });

    test('직접 고른 값이 기기 설정보다 앞선다', () {
      final s = AppSettings(null)..update((s) => s.reduceMotion = false);
      expect(s.reducesMotion(true), isFalse);
      s.update((s) => s.reduceMotion = true);
      expect(s.reducesMotion(false), isTrue);
    });

    test('저장했다 다시 열어도 유지된다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      AppSettings(prefs).update((s) => s.reduceMotion = true);
      expect(AppSettings(prefs).reduceMotion, isTrue);
      AppSettings(prefs).update((s) => s.reduceMotion = null);
      expect(AppSettings(prefs).reduceMotion, isNull);
    });
  });

  test('모션 줄이기면 전환이 짧은 크로스페이드가 된다', () {
    const normal = Duration(milliseconds: 560);
    expect(Motion.duration(normal), normal);
    Motion.reduce = true;
    expect(Motion.duration(normal), Motion.fade);
    const child = SizedBox();
    final w = Motion.transition(kAlwaysCompleteAnimation, child, () => child);
    expect(w, isA<FadeTransition>());
    expect((Motion.page(child) as HeroMode).enabled, isFalse);
    Motion.reduce = false;
    expect(Motion.page(child), same(child));
  });
}
