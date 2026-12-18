import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/state/app_settings.dart';

void main() {
  test('클래식 6종은 같은 속지 그림, 소재 커버 5종은 커버마다 자기 속지 그림', () {
    final classic = ['navy', 'wine', 'forest', 'plum', 'teal', 'ink'];
    for (final id in classic) {
      expect(coverOf(id).pages, 'classic', reason: id);
    }
    for (final c in passportCovers.where((c) => !classic.contains(c.id))) {
      expect(c.pages, c.id, reason: c.id);
    }
  });

  test('소재 커버는 VISA a~d 네 장을 돌아가며, 그림 파일이 모두 있다', () {
    for (final id in ['navy2', 'burg', 'tooled', 'pinkq', 'cow']) {
      final c = coverOf(id);
      expect(c.pageArt(0), 'assets/passport/$id/page_map.webp');
      expect(c.pageArt(1), 'assets/passport/$id/page_profile.webp');
      expect(c.pageArt(5), 'assets/passport/$id/page_visa_d.webp');
      expect(c.pageArt(6), 'assets/passport/$id/page_visa_a.webp');
      for (var i = 0; i < 6; i++) {
        expect(File(c.pageArt(i)!).existsSync(), isTrue, reason: c.pageArt(i));
      }
    }
  });

  test('쪽마다 속지 그림: 지도, 프로필, VISA는 a~n을 차례로 돌아가며', () {
    final c = coverOf('navy');
    expect(c.pageArt(0), 'assets/passport/classic/page_map.webp');
    expect(c.pageArt(1), 'assets/passport/classic/page_profile.webp');
    expect(c.pageArt(2), 'assets/passport/classic/page_visa_a.webp');
    expect(c.pageArt(15), 'assets/passport/classic/page_visa_n.webp');
    expect(c.pageArt(16), 'assets/passport/classic/page_visa_a.webp');
    for (var i = 0; i < 16; i++) {
      expect(File(c.pageArt(i)!).existsSync(), isTrue, reason: c.pageArt(i));
    }
  });
}
