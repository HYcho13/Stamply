import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/widgets/stamp.dart';

void main() {
  test('우표 톱니: 네 모서리와 변 위에 고른 간격으로 구멍이 난다', () {
    const clip = PerforatedClipper(hole: 3, step: 10);
    // 103은 10으로 나누어떨어지지 않지만 10칸(10.3 간격)으로 맞춘다
    final p = clip.getClip(const Size(103, 52));
    for (final corner in const [Offset(0.5, 0.5), Offset(102.5, 0.5), Offset(0.5, 51.5), Offset(102.5, 51.5)]) {
      expect(p.contains(corner), isFalse, reason: '$corner');
    }
    expect(p.contains(const Offset(10.3 * 5, 0.5)), isFalse); // 윗변 구멍
    expect(p.contains(const Offset(10.3 * 5 + 5.15, 0.5)), isTrue); // 구멍 사이 톱니
    expect(p.contains(const Offset(51, 26)), isTrue); // 가운데는 그대로
  });

  test('우표 그림용(edgeOnly)은 바로 안쪽 줄에 구멍을 내지 않는다', () {
    const s = Size(103, 52);
    final inner = const Offset(10.3 * 5, 10.4); // 윗변에서 한 칸 안쪽 격자점
    expect(const PerforatedClipper(hole: 3, step: 10).getClip(s).contains(inner), isFalse);
    expect(const PerforatedClipper(hole: 3, step: 10, edgeOnly: true).getClip(s).contains(inner), isTrue);
  });
}
