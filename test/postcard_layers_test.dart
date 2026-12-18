import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/widgets/postcard_front.dart';

import 'helpers.dart';

void main() {
  group('레이어 JSON', () {
    test('네 종류 모두 JSON을 거쳐도 같은 값', () {
      final layers = <PostcardLayer>[
        MediaLayer(id: 'a', path: 'media/a.jpg', x: .3, y: .4, scale: 1.2, rotation: -.1),
        TextLayer(id: 'b', text: '눈 내리는 6시 42분', color: const Color(0xFFFF3B30), x: .7, y: .2, scale: .9, rotation: .05),
        StickerLayer(id: 'c', sticker: 'tape_pink', x: .1, y: .9, scale: 2, rotation: 1.2),
        StrokeLayer(id: 'd', color: const Color(0xFF007AFF), width: .01, points: const [Offset(.1, .2), Offset(.15, .25), Offset(.2, .22)]),
      ];
      final back = PostcardLayer.listFromJson(jsonDecode(jsonEncode(PostcardLayer.listToJson(layers))) as List);
      expect(back.map((l) => l.runtimeType), [MediaLayer, TextLayer, StickerLayer, StrokeLayer]);
      final m = back[0] as MediaLayer, t = back[1] as TextLayer, s = back[2] as StickerLayer, k = back[3] as StrokeLayer;
      expect((m.path, m.x, m.y, m.scale, m.rotation), ('media/a.jpg', .3, .4, 1.2, -.1));
      expect((t.text, t.color, t.scale), ('눈 내리는 6시 42분', const Color(0xFFFF3B30), .9));
      expect((s.sticker, s.rotation), ('tape_pink', 1.2));
      expect((k.color, k.width), (const Color(0xFF007AFF), .01));
      expect(k.points, const [Offset(.1, .2), Offset(.15, .25), Offset(.2, .22)]);
      expect(k.movable, isFalse);
    });

    test('획의 점은 소수 넷째 자리까지만 저장한다', () {
      final j = StrokeLayer(id: 's', color: const Color(0xFF000000), width: .0123456, points: const [Offset(.123456, .987654)]).toJson();
      expect(j['points'], [.1235, .9877]);
      expect(j['width'], .0123);
    });

    test('모르는 종류는 오류', () {
      expect(() => PostcardLayer.fromJson({'type': 'hologram', 'id': 'x'}), throwsFormatException);
    });
  });

  group('엽서 모델', () {
    test('레이어가 없는 예전 엽서는 사진을 흩어 놓은 배치를 만든다(같은 엽서는 늘 같은 배치)', () {
      final paths = ['a.jpg', 'b.jpg', 'c.jpg', 'd.jpg', 'e.jpg'];
      final one = scatterMedia(paths, seed: 's1'), two = scatterMedia(paths, seed: 's1');
      expect(one.map((l) => l.path), paths);
      expect(one.map((l) => (l.x, l.y, l.rotation)), two.map((l) => (l.x, l.y, l.rotation)));
      for (final l in one) {
        expect(l.x, inInclusiveRange(0, 1));
        expect(l.y, inInclusiveRange(0, 1));
      }
      expect(scatterMedia(['a.jpg'], seed: 'x').single.rotation, 0);
    });

    test('ensureLayers는 한 번 만들면 그대로 쓴다', () {
      final card = Postcard(media: [photo('a.jpg')]);
      final first = card.ensureLayers('i1');
      first.add(StickerLayer(id: 's', sticker: 'heart'));
      expect(card.ensureLayers('i1').length, 2);
    });

    test('레이어에서 뺀 사진은 원본 목록에서도 빠지고, 뺀 것을 돌려준다', () {
      final card = Postcard(media: [photo('a.jpg'), photo('b.jpg'), photo('c.jpg')]);
      card.ensureLayers('i').removeWhere((l) => l is MediaLayer && l.path == 'b.jpg');
      final removed = card.pruneMedia();
      expect(removed.map((m) => m.path), ['b.jpg']);
      expect(card.media.map((m) => m.path), ['a.jpg', 'c.jpg']);
    });

    test('레이어를 연 적 없으면 원본을 건드리지 않는다', () {
      final card = Postcard(media: [photo('a.jpg')]);
      expect(card.pruneMedia(), isEmpty);
      expect(card.media.length, 1);
    });

    test('사진·레이어·메모가 모두 없으면 빈 엽서', () {
      expect(Postcard().isEmpty, isTrue);
      expect(Postcard(layers: []).isEmpty, isTrue);
      expect(Postcard(memo: '메모').isEmpty, isFalse);
      expect(Postcard(layers: [TextLayer(id: 't', text: '안녕', color: const Color(0xFF000000))]).isEmpty, isFalse);
    });

    test('엽서 JSON(예전 저장 형식)에 레이어가 함께 실리고, 없으면 null', () {
      final card = Postcard(media: [photo('a.jpg')], memo: 'm', layers: [StickerLayer(id: 's', sticker: 'star')]);
      final back = Postcard.fromJson(jsonDecode(jsonEncode(card.toJson())) as Map<String, dynamic>);
      expect((back.layers!.single as StickerLayer).sticker, 'star');
      expect(Postcard.fromJson({'media': [], 'memo': ''}).layers, isNull);
    });
  });

  group('손가락 판정', () {
    const canvas = Size(300, 200);
    final card = Postcard(media: [photo('a.jpg', aspect: 1)]);

    test('사진 안쪽은 맞고 바깥은 아니다', () {
      // 너비 300*.46 = 138, 정사각형, 가운데 (150,100)
      final l = MediaLayer(id: 'm', path: 'a.jpg');
      expect(layerContains(l, const Offset(150, 100), canvas, card), isTrue);
      expect(layerContains(l, const Offset(150 + 60, 100), canvas, card), isTrue);
      expect(layerContains(l, const Offset(150 + 90, 100), canvas, card), isFalse);
    });

    test('돌린 사진은 돌린 모양대로 판정한다', () {
      final l = MediaLayer(id: 'm', path: 'a.jpg', rotation: math.pi / 4);
      // 45도 돌린 정사각형: 꼭짓점은 대각선 쪽으로 약 97px, 변 가운데는 69px
      expect(layerContains(l, const Offset(150 + 92, 100), canvas, card, slop: 0), isTrue);
      expect(layerContains(l, const Offset(150 + 60, 100 - 60), canvas, card, slop: 0), isFalse);
    });

    test('겹치면 위에 있는 레이어가 먼저, 펜 획은 잡히지 않는다', () {
      final under = MediaLayer(id: 'under', path: 'a.jpg');
      final over = StickerLayer(id: 'over', sticker: 'heart');
      final stroke = StrokeLayer(id: 'pen', color: const Color(0xFF000000), width: .01, points: const [Offset(.5, .5)]);
      expect(hitLayer([under, over, stroke], const Offset(150, 100), canvas, card)!.id, 'over');
      expect(hitLayer([over, under], const Offset(150, 100), canvas, card)!.id, 'under');
      expect(hitLayer([stroke], const Offset(150, 100), canvas, card), isNull);
    });
  });
}
