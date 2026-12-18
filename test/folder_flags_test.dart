import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/screens/home/trip_folder.dart';

void main() {
  test('폴더 국기: 6개까지는 모두, 7개 이상이면 5개 + 더 있음', () {
    void check(List<String> input, List<String> flags, bool more) {
      final (f, m) = FolderFlags.layout(input);
      expect(f, flags);
      expect(m, more);
    }

    check(['IT'], ['IT'], false);
    final six = ['IT', 'FR', 'ES', 'PT', 'DE', 'AT'];
    check(six, six, false);
    check([...six, 'CH'], ['IT', 'FR', 'ES', 'PT', 'DE'], true);
  });
}
