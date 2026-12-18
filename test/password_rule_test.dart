import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/screens/share/account_sheets.dart';

void main() {
  test('새 비밀번호는 영문+숫자 8자 이상', () {
    expect(strongEnoughPassword('abc123'), isFalse);
    expect(strongEnoughPassword('abcdefgh'), isFalse);
    expect(strongEnoughPassword('12345678'), isFalse);
    expect(strongEnoughPassword('stamply2026'), isTrue);
  });
}
