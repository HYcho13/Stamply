import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/widgets/liquid_glass.dart';
import 'package:stamply/widgets/passport_cover_art.dart';

void main() {
  group('LiquidGlassTheme', () {
    test('라이트·다크 프리셋은 요청한 광학 값을 따른다', () {
      const l = LiquidGlassTheme.light, d = LiquidGlassTheme.dark;
      expect(l.tintOpacity, inInclusiveRange(.45, .65));
      expect(d.tintOpacity, inInclusiveRange(.35, .55));
      expect(l.rimStart.a, closeTo(.8, .01));
      expect(l.rimEnd.a, closeTo(.2, .01));
      expect(d.rimStart.a, closeTo(.35, .01));
      expect(d.rimEnd.a, closeTo(.05, .01));
      expect(l.shadowColor.a, closeTo(.08, .01));
      expect(l.shadowBlur, 24);
      expect(d.shadowColor.a, closeTo(.45, .01));
      expect(d.shadowBlur, 30);
      expect(l.radius, inInclusiveRange(24, 32));
    });

    test('lerp 양 끝은 각 프리셋, 가운데는 사이 값', () {
      const l = LiquidGlassTheme.light, d = LiquidGlassTheme.dark;
      expect(l.lerp(d, 0).blur, l.blur);
      expect(l.lerp(d, 1).blur, d.blur);
      expect(l.lerp(d, .5).blur, (l.blur + d.blur) / 2);
      expect(l.lerp(d, .4).isDark, isFalse);
      expect(l.lerp(d, .6).isDark, isTrue);
      expect(l.copyWith(radius: 30).radius, 30);
    });

    testWidgets('of: 밝기를 주면 그 프리셋, 안 주면 앱 테마', (tester) async {
      late LiquidGlassTheme fromTheme, forcedDark;
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: const [LiquidGlassTheme.light]),
        home: Builder(builder: (c) {
          fromTheme = LiquidGlassTheme.of(c);
          forcedDark = LiquidGlassTheme.of(c, dark: true);
          return const SizedBox();
        }),
      ));
      expect(fromTheme.isDark, isFalse);
      expect(forcedDark.isDark, isTrue);
    });
  });

  group('LiquidGlassContainer', () {
    Widget host({required bool reduce}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: const Center(child: LiquidGlassContainer(child: SizedBox(width: 80, height: 40))),
          ),
        );

    testWidgets('평소에는 뒤를 흐리는 유리', (tester) async {
      await tester.pumpWidget(host(reduce: false));
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('모션 줄이기면 흐림 없는 불투명한 판', (tester) async {
      await tester.pumpWidget(host(reduce: true));
      expect(find.byType(BackdropFilter), findsNothing);
    });

    testWidgets('누르면 줄었다가 스프링으로 돌아온다', (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Center(child: LiquidGlassContainer(onTap: () => taps++, child: const SizedBox(width: 80, height: 40))),
      ));
      final g = await tester.startGesture(tester.getCenter(find.byType(LiquidGlassContainer)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      Transform t() => tester.widget<Transform>(find.descendant(of: find.byType(LiquidGlassContainer), matching: find.byType(Transform)).first);
      expect(t().transform.entry(1, 1), lessThan(1));
      await g.up();
      await tester.pumpAndSettle();
      expect(t().transform.entry(1, 1), closeTo(1, .001));
      expect(taps, 1);
    });
  });

  test('클래식 커버 물들이기: 네이비 평균 휘도는 목표 색이 된다', () {
    const target = Color(0xFF5C1A2A);
    final m = PassportCoverArt.tintMatrix(target);
    // 회색 42(네이비 평균 휘도)를 넣으면 목표 색이 나온다
    double row(int i) => (m[i * 5] + m[i * 5 + 1] + m[i * 5 + 2]) * 42;
    expect(row(0), closeTo(target.r * 255, .5));
    expect(row(1), closeTo(target.g * 255, .5));
    expect(row(2), closeTo(target.b * 255, .5));
  });
}
