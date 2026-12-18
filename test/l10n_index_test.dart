import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/l10n/lang.dart';
import 'package:stamply/services/index_letters.dart';
import 'package:stamply/widgets/passport_cover_art.dart';

void main() {
  group('색인 글자', () {
    test('한글은 첫소리, 쌍자음은 예사소리로 묶는다', () {
      expect(IndexLetters.of('가나'), 'ㄱ');
      expect(IndexLetters.of('까오'), 'ㄱ');
      expect(IndexLetters.of('뉴질랜드'), 'ㄴ');
      expect(IndexLetters.of('싱가포르'), 'ㅅ');
      expect(IndexLetters.of('쌍'), 'ㅅ');
      expect(IndexLetters.of('헝가리'), 'ㅎ');
    });

    test('라틴 글자는 대문자, 악센트는 떼고, 그 밖은 #', () {
      expect(IndexLetters.of('japan'), 'J');
      expect(IndexLetters.of("Côte d'Ivoire"), 'C');
      expect(IndexLetters.of('Österreich'), 'O');
      expect(IndexLetters.of('1st'), '#');
      expect(IndexLetters.of(''), '#');
    });

    test('글자마다 첫 자리, 없는 글자는 다음 글자 자리', () {
      final m = IndexLetters.firstIndex(['가나', '그리스', '네팔', '덴마크'], IndexLetters.hangul);
      expect(m['ㄱ'], 0);
      expect(m['ㄴ'], 2);
      expect(m['ㄷ'], 3);
      expect(m['ㄹ'], 4, reason: 'ㄹ 이후로 항목이 없으면 끝');
    });
  });

  testWidgets('언어를 바꾸면 떠 있는 화면이 상태를 지킨 채 다시 그려진다', (tester) async {
    L10n.lang = AppLang.ko;
    addTearDown(() => L10n.lang = AppLang.ko);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Column(children: [const _Label(), TextField(controller: TextEditingController(text: '그대로'))]))));
    expect(find.text('일정 추가'), findsOneWidget);
    L10n.apply(AppLang.en);
    await tester.pump();
    expect(find.text('Add plan'), findsOneWidget);
    expect(find.text('그대로'), findsOneWidget);
    L10n.apply(AppLang.ko);
    await tester.pump();
    expect(find.text('일정 추가'), findsOneWidget);
  });

  group('여권 제목', () {
    tearDown(() => L10n.lang = AppLang.ko);

    test('이름이 있으면 "{이름}의 여권", 없으면 "여권"', () {
      expect(PassportTitle.text('지민', AppLang.ko), '지민의 여권');
      expect(PassportTitle.text('  ', AppLang.ko), '여권');
      expect(PassportTitle.text('Jimin', AppLang.en), "Jimin's Passport");
      expect(PassportTitle.text('', AppLang.en), 'Passport');
    });

    test('화면 언어를 따른다', () {
      L10n.lang = AppLang.en;
      expect(PassportTitle.text('Mina'), "Mina's Passport");
    });
  });
}
class _Label extends StatelessWidget {
  const _Label();
  @override
  Widget build(BuildContext context) => Text(tr('일정 추가', 'Add plan'));
}
