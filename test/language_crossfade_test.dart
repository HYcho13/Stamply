import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/l10n/lang.dart';
import 'package:stamply/widgets/language_popup.dart';

void main() {
  tearDown(() => L10n.resolve(AppLang.ko));

  testWidgets('언어를 바꾸면 이전 화면을 덮었다가 천천히 걷어 낸다', (t) async {
    L10n.resolve(AppLang.ko);
    await t.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: LanguageCrossfade(child: Builder(builder: (_) => Center(child: Text(tr('안녕', 'Hello'))))),
    ));
    expect(find.byType(RawImage), findsNothing);

    L10n.apply(AppLang.en);
    await t.pump();
    expect(find.text('Hello'), findsOneWidget, reason: '새 문구는 바로 아래에 그려진다');
    expect(find.byType(RawImage), findsOneWidget, reason: '이전 화면을 찍어 덮는다');

    await t.pump(const Duration(milliseconds: 260));
    final fade = t.widget<FadeTransition>(find.ancestor(of: find.byType(RawImage), matching: find.byType(FadeTransition)));
    expect(fade.opacity.value, inExclusiveRange(0, 1), reason: '중간쯤이면 반쯤 흐려져 있다');

    await t.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing, reason: '다 걷어 내면 덮개를 치운다');

    L10n.apply(AppLang.en);
    await t.pump();
    expect(find.byType(RawImage), findsNothing, reason: '같은 언어면 아무 일도 없다');
  });
}
