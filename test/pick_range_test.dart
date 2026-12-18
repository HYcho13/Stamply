import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/widgets/pickers.dart';

void main() {
  test('날짜 범위: 시작 → 끝, 앞을 누르면 새 시작, 범위가 있으면 다시 시작', () {
    var r = pickRange(null, null, '2026-12-20');
    expect(r, (start: '2026-12-20', end: null));
    r = pickRange(r.start, r.end, '2026-12-24');
    expect(r, (start: '2026-12-20', end: '2026-12-24'));
    expect(pickRange('2026-12-20', null, '2026-12-18'), (start: '2026-12-18', end: null));
    expect(pickRange('2026-12-20', null, '2026-12-20'), (start: '2026-12-20', end: '2026-12-20'));
    expect(pickRange('2026-12-20', '2026-12-24', '2026-12-22'), (start: '2026-12-22', end: null));
  });
}
