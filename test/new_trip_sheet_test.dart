import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/screens/home/new_trip_sheet.dart';
import 'package:stamply/services/cities.dart';
import 'package:stamply/services/world.dart';

void expectResult(({String title, List<Destination> destinations})? r, String title, List<Destination> destinations) {
  expect(r, isNotNull);
  expect(r!.title, title);
  expect(r.destinations, destinations);
}

void main() {
  setUpAll(() {
    World.instance = World(cols: 1, rows: 1, countries: const [('JP', '일본'), ('GM', '감비아'), ('FR', '프랑스'), ('IT', '이탈리아')], dots: const []);
  });

  group('도시 목록', () {
    test('나라 코드로 주요 도시를 찾고, 키로 이름을 찾는다', () {
      expect(Cities.of('jp').first, ('JP-tokyo', '도쿄'));
      expect(Cities.of('GM'), isEmpty);
      expect(Cities.of(null), isEmpty);
      expect(Cities.name('KR-busan'), '부산');
      expect(Cities.name('KR-nowhere'), isNull);
      expect(Cities.name(null), isNull);
    });

    test('도시 키는 모두 그 나라 코드로 시작하고 겹치지 않는다', () {
      final keys = <String>{};
      Cities.byCountry.forEach((cc, l) {
        for (final (k, _) in l) {
          expect(k.startsWith('$cc-'), isTrue, reason: k);
          expect(keys.add(k), isTrue, reason: '$k 중복');
        }
      });
    });
  });

  group('새 여행 창', () {
    Future<Future<({String title, List<Destination> destinations})?> Function()> setup(WidgetTester tester) async {
      ({String title, List<Destination> destinations})? result;
      var done = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showNewTripSheet(context);
                done = true;
              },
              child: const Text('열기'),
            ),
          ),
        ),
      ));
      return () async {
        expect(done, isTrue);
        return result;
      };
    }

    TextField countryField(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField).at(1));

    testWidgets('고른 나라는 칸 안에 보이고, 도시가 있으면 도시를 고를 수 있다', (tester) async {
      final result = await setup(tester);
      await tester.pump();
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Tokyo trip');
      await tester.tap(find.text('나라 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('일본'));
      await tester.pumpAndSettle();

      expect(countryField(tester).controller!.text, '일본');
      // 도시 목록이 이어서 열린다
      expect(find.text('선택 안 함'), findsOneWidget);
      await tester.tap(find.text('오사카'));
      await tester.pumpAndSettle();
      expect(countryField(tester).controller!.text, '일본 / 오사카', reason: '고른 도시는 나라 칸으로 올라간다');
      expect(find.text('도시 선택'), findsNothing);
      expect(find.text('선택 안 함'), findsNothing);
      expect(find.text('나라 추가'), findsOneWidget, reason: '아래에 빈 나라 칸이 생긴다');

      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expectResult(await result(), 'Tokyo trip', const [Destination('JP', 'JP-osaka')]);
    });

    testWidgets('나라를 바꾸면 도시가 지워지고, 도시가 없는 나라는 도시 칸이 없다', (tester) async {
      final result = await setup(tester);
      await tester.pump();
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Trip');

      await tester.tap(find.text('나라 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('일본'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('도쿄'));
      await tester.pumpAndSettle();

      // 나라 칸을 다시 열어 적어서 찾는다
      await tester.tap(find.byType(TextField).at(1));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), '감비');
      await tester.pumpAndSettle();
      await tester.tap(find.text('감비아'));
      await tester.pumpAndSettle();

      expect(countryField(tester).controller!.text, '감비아');
      expect(find.textContaining('도시 선택'), findsNothing);

      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expectResult(await result(), 'Trip', const [Destination('GM')]);
    });

    testWidgets('도시는 선택 안 함으로 둘 수 있다', (tester) async {
      final result = await setup(tester);
      await tester.pump();
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Paris');
      await tester.tap(find.text('나라 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('프랑스'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('선택 안 함'));
      await tester.pumpAndSettle();
      expect(find.text('도시 선택'), findsOneWidget, reason: '도시를 고르지 않으면 도시 칸은 남는다');

      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expectResult(await result(), 'Paris', const [Destination('FR')]);
    });

    testWidgets('여러 나라를 고르고, 뺄 수 있다', (tester) async {
      final result = await setup(tester);
      await tester.pump();
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Europe');

      await tester.tap(find.text('나라 선택'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('이탈리아'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('밀라노'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('나라 추가'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('프랑스'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('파리'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('나라 추가'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('감비아'));
      await tester.pumpAndSettle();
      expect([for (final f in tester.widgetList<TextField>(find.byType(TextField)).skip(1)) f.controller!.text], ['이탈리아 / 밀라노', '프랑스 / 파리', '감비아', '']);

      // 프랑스 빼기
      await tester.tap(find.byTooltip('이 나라 빼기').at(1));
      await tester.pumpAndSettle();

      await tester.tap(find.text('만들기'));
      await tester.pumpAndSettle();
      expectResult(await result(), 'Europe', const [Destination('IT', 'IT-milan'), Destination('GM')]);
    });
  });
}
