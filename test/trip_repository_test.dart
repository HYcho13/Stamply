import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';

import 'helpers.dart';

void main() {
  late TripRepository repo;
  setUp(() async {
    repo = memoryRepo();
    await repo.saveTrip(Trip(id: 't1', title: 'Sapporo', startDay: '2026-11-03', endDay: '2026-11-06'));
  });
  tearDown(() => repo.db.close());

  test('여행을 다시 저장하면 덮어쓰고 목록은 sortOrder 순', () async {
    await repo.saveTrip(Trip(id: 't0', title: 'Tokyo', sortOrder: -1));
    await repo.saveTrip(Trip(id: 't1', title: '삿포로', startDay: '2026-11-03', endDay: '2026-11-07'));
    final trips = await repo.trips();
    expect(trips.map((t) => (t.id, t.title, t.endDay)), [('t0', 'Tokyo', null), ('t1', '삿포로', '2026-11-07')]);
  });

  test('일정·엽서·사진을 저장하고 같은 모습으로 읽는다(사진 순서 유지)', () async {
    final video = MediaItem(path: 'assets/sample/sushi.mp4', kind: MediaKind.video, aspect: 4 / 3, isAsset: true);
    await repo.saveItem(item('a', '2026-11-05', '12:30',
        order: 3, done: true, card: Postcard(memo: '접시가 계속', media: [video, photo('media/b.jpg', aspect: 1.5), photo('media/c.jpg')])));
    final got = (await repo.items('t1')).single;
    expect((got.id, got.tripId, got.day, got.time, got.order, got.done), ('a', 't1', '2026-11-05', '12:30', 3, true));
    expect(got.card!.memo, '접시가 계속');
    expect(got.card!.media.map((m) => (m.path, m.kind, m.aspect, m.isAsset)), [
      ('assets/sample/sushi.mp4', MediaKind.video, 4 / 3, true),
      ('media/b.jpg', MediaKind.image, 1.5, false),
      ('media/c.jpg', MediaKind.image, .75, false),
    ]);
  });

  test('다시 저장하면 사진 목록을 통째로 바꾸고, 엽서를 빼면 사진도 지운다', () async {
    final it = item('a', 'd', '', card: Postcard(media: [photo('1.jpg'), photo('2.jpg')]));
    await repo.saveItem(it);
    it.card = Postcard(media: [photo('3.jpg')]);
    await repo.saveItem(it);
    expect((await repo.items('t1')).single.card!.media.map((m) => m.path), ['3.jpg']);

    it.card = null;
    await repo.saveItem(it);
    expect((await repo.items('t1')).single.card, isNull);
    expect(await repo.db.select(repo.db.mediaItems).get(), isEmpty);
  });

  test('일정을 지우면 엽서와 사진 행도 지워진다', () async {
    await repo.saveItem(item('a', 'd', '', card: Postcard(media: [photo('1.jpg')])));
    await repo.deleteItem('a');
    expect(await repo.db.select(repo.db.postcards).get(), isEmpty);
    expect(await repo.db.select(repo.db.mediaItems).get(), isEmpty);
  });

  test('여행을 지우면 일정과 꾸미기도 지워진다', () async {
    await repo.saveItem(item('a', 'd', '', card: Postcard(media: [photo('1.jpg')])));
    await repo.saveTheme('t1', 'schedule', TabTheme(mode: BgMode.color));
    await repo.deleteTrip('t1');
    expect(await repo.db.select(repo.db.tripItems).get(), isEmpty);
    expect(await repo.db.select(repo.db.mediaItems).get(), isEmpty);
    expect(await repo.db.select(repo.db.tabThemes).get(), isEmpty);
  });

  test('여행마다 일정이 따로 읽힌다', () async {
    await repo.saveTrip(Trip(id: 't2', title: 'Osaka'));
    await repo.saveItems([item('a', 'd', ''), item('b', 'd', '', tripId: 't2')]);
    expect((await repo.items('t1')).map((e) => e.id), ['a']);
    expect((await repo.items('t2')).map((e) => e.id), ['b']);
  });

  test('없는 여행에 일정을 넣으면 거절한다(외래 키)', () async {
    expect(() => repo.saveItem(item('x', 'd', '', tripId: 'nope')), throwsA(anything));
  });

  test('꾸미기를 탭별로 저장하고 덮어쓴다', () async {
    await repo.saveTheme('t1', 'schedule', TabTheme(accent: const Color(0xFF007AFF), mode: BgMode.image, imagePath: 'media/bg.jpg', blur: 12, imageDark: true));
    await repo.saveTheme('t1', 'collage', TabTheme(mode: BgMode.color, color: const Color(0xFFEDE9F6)));
    await repo.saveTheme('t1', 'collage', TabTheme(mode: BgMode.none));
    final m = await repo.themes('t1');
    final s = m['schedule']!;
    expect((s.accent, s.mode, s.imagePath, s.blur, s.imageDark, s.isDark), (const Color(0xFF007AFF), BgMode.image, 'media/bg.jpg', 12.0, true, true));
    expect(m['collage']!.mode, BgMode.none);
    expect(m['collage']!.accent, isNull);
  });
}
