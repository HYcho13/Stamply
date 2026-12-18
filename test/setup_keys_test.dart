import 'package:flutter_test/flutter_test.dart';

import '../tool/setup_keys.dart';

void main() {
  const example = {'MAPBOX_ACCESS_TOKEN': 'Mapbox 공개 토큰(pk.로 시작). 여정 지도에 쓴다', 'SUPABASE_URL': 'https://<프로젝트>.supabase.co'};

  test('새 폴더의 빈 칸을 원본에서 채운다', () {
    final m = mergeKeys({'SUPABASE_URL': 'https://a.supabase.co', 'MAPBOX_ACCESS_TOKEN': ''}, {'MAPBOX_ACCESS_TOKEN': 'pk.abc', 'SUPABASE_URL': 'https://a.supabase.co'});
    expect(m.local['MAPBOX_ACCESS_TOKEN'], 'pk.abc');
    expect(m.filledLocal, ['MAPBOX_ACCESS_TOKEN']);
    expect(m.savedCentral, isEmpty);
    expect(m.conflicts, isEmpty);
  });

  test('원본에 없던 키는 이 폴더에서 원본으로 올린다', () {
    final m = mergeKeys({'MAPBOX_ACCESS_TOKEN': 'pk.abc', 'EXTRA': 'x'}, {});
    expect(m.central['MAPBOX_ACCESS_TOKEN'], 'pk.abc');
    expect(m.savedCentral, containsAll(['MAPBOX_ACCESS_TOKEN', 'EXTRA']));
  });

  test('예시 문구나 pk.로 시작하지 않는 Mapbox 값은 없는 것으로 본다', () {
    final m = mergeKeys(Map.of(example), {'MAPBOX_ACCESS_TOKEN': 'pk.real', 'SUPABASE_URL': 'https://b.supabase.co'}, example: example);
    expect(m.local['MAPBOX_ACCESS_TOKEN'], 'pk.real');
    expect(m.local['SUPABASE_URL'], 'https://b.supabase.co');
    expect(usable('sk.secret', const {}, 'MAPBOX_ACCESS_TOKEN'), isFalse);
    // 원본에 예시 문구가 올라가지 않는다
    expect(mergeKeys(Map.of(example), {}, example: example).savedCentral, isEmpty);
  });

  test('양쪽 값이 다르면 이 폴더 값을 두고 알려 준다', () {
    final m = mergeKeys({'MAPBOX_ACCESS_TOKEN': 'pk.new'}, {'MAPBOX_ACCESS_TOKEN': 'pk.old'});
    expect(m.local['MAPBOX_ACCESS_TOKEN'], 'pk.new');
    expect(m.central['MAPBOX_ACCESS_TOKEN'], 'pk.old');
    expect(m.conflicts, ['MAPBOX_ACCESS_TOKEN']);
  });
}
