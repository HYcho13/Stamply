import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/collage_deco.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/screens/collage/collage_layout.dart';
import 'package:stamply/services/palette.dart';
import 'package:stamply/services/sticker_tools.dart';

import 'helpers.dart';

TripItem withPhotos(String id, String day, String time, int n, {String place = ''}) =>
    item(id, day, time, card: Postcard(media: [for (var i = 0; i < n; i++) photo('media/$id$i.jpg')]))..place = place;

void main() {
  group('콜라주 배치', () {
    final cards = [
      withPhotos('a', '2026-11-03', '09:00', 2, place: '공항'),
      withPhotos('b', '2026-11-03', '13:00', 1, place: '공항'),
      withPhotos('c', '2026-11-04', '10:00', 1, place: '신궁'),
      withPhotos('d', '2026-11-05', '11:00', 3),
    ];

    test('사진마다 자리가 하나씩, 같은 장소는 한 묶음', () {
      final l = collageLayout(cards);
      expect(l.slots.length, 7);
      expect(l.slots.map((s) => s.key).toSet().length, 7);
      expect(l.slots.where((s) => s.label == '공항').length, 3);
      // 판 안에 들어온다
      for (final s in l.slots) {
        expect(s.rect.left, greaterThan(0));
        expect(s.rect.right, lessThan(boardWidth));
      }
      expect(l.height, greaterThanOrEqualTo(l.slots.map((s) => s.rect.bottom).reduce((a, b) => a > b ? a : b)));
    });

    test('같은 입력이면 늘 같은 배치', () {
      final a = collageLayout(cards), b = collageLayout(cards);
      expect([for (final s in a.slots) (s.rect, s.rot)], [for (final s in b.slots) (s.rect, s.rot)]);
    });

    test('여러 장 엽서는 첫 사진에만 장수 표시', () {
      final l = collageLayout(cards);
      expect(l.slots.where((s) => s.first).map((s) => s.key), ['a:0', 'd:0']);
    });

    test('격자 보기: 날짜마다 라벨, 3열 정사각형, 시간순', () {
      final g = flatLayout(collageLayout(cards).slots, CollageMode.grid);
      expect(g.labels.map((l) => (l.day, l.index)), [('2026-11-03', 0), ('2026-11-04', 1), ('2026-11-05', 2)]);
      final day1 = g.slots.where((s) => s.item.day == '2026-11-03').toList();
      expect(day1.map((s) => s.key), ['a:0', 'a:1', 'b:0']);
      expect(day1.every((s) => s.rect.width == s.rect.height && s.rot == 0), isTrue);
    });

    test('날짜별 묶음: 두 열로 번갈아', () {
      final g = flatLayout(collageLayout(cards).slots, CollageMode.days);
      final x = {for (final l in g.labels) l.day: l.pos.dx};
      expect(x['2026-11-03']! < boardWidth / 2, isTrue);
      expect(x['2026-11-04']! > boardWidth / 2, isTrue);
    });
  });

  group('콜라주 꾸미기 저장', () {
    test('사진 옮김·꾸미기 항목·획이 그대로 돌아온다', () {
      final d = CollageDeco()
        ..photo('a:0').dx = 12
        ..photo('a:0').shape = PhotoShape.heart
        ..inkZ = 22;
      d.items.add(DecoItem(kind: DecoKind.chip, x: 10, y: 20, text: '공항', chip: ChipType.place, at: 'a:0', ox: -3, oy: 4, color: const Color(0xFFFF5A5F)));
      d.items.add(DecoItem(kind: DecoKind.music, x: 1, y: 2, text: '곡', artist: '가수', url: 'https://youtu.be/x', platform: 'yt', style: MusicStyle.compact));
      d.strokes.add(Stroke(brush: Brush.crayon, color: const Color(0xFF3B82F6), width: 9, points: [const Offset(1.23, 4.56), const Offset(7, 8)]));
      final back = CollageDeco.decode(d.encode());
      expect((back.photos['a:0']!.dx, back.photos['a:0']!.shape, back.inkZ), (12.0, PhotoShape.heart, 22));
      final chip = back.items[0];
      expect((chip.kind, chip.text, chip.at, chip.ox, chip.color), (DecoKind.chip, '공항', 'a:0', -3.0, const Color(0xFFFF5A5F)));
      expect((back.items[1].style, back.items[1].artist), (MusicStyle.compact, '가수'));
      expect(back.strokes.single.brush, Brush.crayon);
      expect(back.strokes.single.points, [const Offset(1.2, 4.6), const Offset(7, 8)]);
    });

    test('글자 글꼴이 저장되고, 예전 데이터는 기본 글꼴', () {
      final d = CollageDeco()..items.add(DecoItem(kind: DecoKind.text, x: 0, y: 0, text: '안녕', font: 'serif'));
      expect(CollageDeco.decode(d.encode()).items.single.font, 'serif');
      final old = DecoItem.fromJson({'k': 'text', 'x': 0, 'y': 0, 's': '옛 글자'});
      expect(old.font, 'sans');
    });

    test('망가진 JSON이면 빈 꾸미기', () {
      expect(CollageDeco.decode('{oops').isEmpty, isTrue);
      expect(CollageDeco.decode(null).isEmpty, isTrue);
    });
  });

  test('대표색: 많은 색부터, 비슷한 색은 하나로', () {
    final px = <int>[];
    for (var i = 0; i < 60; i++) {
      px.addAll([250, 10, 10, 255]);
    }
    for (var i = 0; i < 30; i++) {
      px.addAll([10, 10, 250, 255]);
    }
    for (var i = 0; i < 20; i++) {
      px.addAll([245, 12, 14, 255]); // 빨강과 거의 같음
    }
    final c = Palette.dominant(px, 3);
    expect(c.length, 2);
    expect((c[0].r > .9, c[1].b > .9), (true, true));
  });

  test('배경 지우기: 모서리와 이어진 비슷한 색만 투명하게', () {
    // 5x5, 테두리는 흰색, 가운데 3x3은 빨강
    final a = Uint8List(5 * 5 * 4);
    for (var y = 0; y < 5; y++) {
      for (var x = 0; x < 5; x++) {
        final inner = x > 0 && x < 4 && y > 0 && y < 4;
        a.setAll((y * 5 + x) * 4, inner ? [220, 30, 30, 255] : [255, 255, 255, 255]);
      }
    }
    StickerTools.removeBackground(a, 5, 5, 40);
    int alpha(int x, int y) => a[(y * 5 + x) * 4 + 3];
    expect((alpha(0, 0), alpha(4, 2), alpha(2, 2), alpha(1, 1)), (0, 0, 255, 255));
  });

  test('탭 배경 꾸미기: 그라데이션·프리셋이 저장된다', () {
    final t = TabTheme(mode: BgMode.color, color: const Color(0xFF1C1C1E), gradient: true, color2: const Color(0xFF24324A), angle: 90);
    final back = TabTheme.fromJson(t.toJson());
    expect((back.hasGradient, back.color2, back.angle, back.isDark), (true, const Color(0xFF24324A), 90.0, true));
    expect(TabTheme(mode: BgMode.preset, preset: BgPreset.board).isDark, isTrue);
    expect(TabTheme(mode: BgMode.preset, preset: BgPreset.paper).isDark, isFalse);
    expect(TabTheme(mode: BgMode.cards).isDark, isTrue);
  });

  test('그라데이션: 여러 색·원형 스타일이 저장되고 밝기를 판단한다', () {
    const white = Color(0xFFFFFFFF), black = Color(0xFF000000), navy = Color(0xFF24324A);
    final t = TabTheme(mode: BgMode.color, color: white, gradient: true, color2: navy, moreColors: [black], radial: true, angle: 45);
    final back = TabTheme()..applyExtra(t.extraJson());
    expect((back.radial, back.angle), (true, 45.0));
    expect(back.moreColors, [black]);
    expect(TabTheme.fromJson(t.toJson()).gradientColors, [white, navy, black]);
    // 원형은 바깥(마지막 색)이 화면 위쪽에 깔린다
    expect(t.isDark, isTrue);
    expect((t.copy()..moreColors = [white]..color = black).isDark, isFalse);
    // 두 색 선형은 예전 계산과 같다
    expect(TabTheme.gradientToneOf([white, black], 0), TabTheme.gradientTone(white, black, 0));
    expect(TabTheme.gradientToneOf([white, black], 0), isTrue); // 0°: 끝 색(검정)이 위
    expect(TabTheme.gradientToneOf([white, white, black], 180), isFalse); // 180°: 첫 색(흰)이 위
    // 예전 데이터(새 칸 없음)는 선형·두 색
    final old = TabTheme()..applyExtra({'gradient': true, 'color2': navy.toARGB32(), 'angle': 160});
    expect(old.radial, isFalse);
    expect(old.moreColors, isEmpty);
  });
}
