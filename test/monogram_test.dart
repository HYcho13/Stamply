import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/screens/user/user_view.dart';

void main() {
  test('프로필 모노그램 글자', () {
    expect(monogram(''), '');
    expect(monogram('   '), '');
    expect(monogram('홍길동'), '홍');
    expect(monogram('jimin'), 'J');
    expect(monogram('Ji Min Kim'), 'JK');
    expect(monogram(' anna  lee '), 'AL');
    expect(monogram('Anna 이'), 'A');
  });
}
