import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/state/trip_store.dart';

import 'helpers.dart';

void main() {
  late TripRepository repo;
  late TripStore store;

  setUp(() async {
    repo = memoryRepo();
    await repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
    store = await TripStore.open(repo, tripId: 't1');
  });
  tearDown(() => repo.db.close());

  group('정렬', () {
    test('하루 일정은 시간순, 시간이 없는 일정은 맨 뒤, 같은 시간은 입력 순서', () {
      store.items = [
        item('noTime', '2026-11-05', ''),
        item('b', '2026-11-05', '12:30', order: 2),
        item('a', '2026-11-05', '12:30', order: 1),
        item('early', '2026-11-05', '09:00'),
        item('otherDay', '2026-11-04', '08:00'),
      ];
      expect(store.itemsOf('2026-11-05').map((e) => e.id), ['early', 'a', 'b', 'noTime']);
    });

    test('날짜 탭은 일정이 있는 날만, 오름차순, 중복 없이', () {
      store.items = [item('a', '2026-11-05', ''), item('b', '2026-11-03', ''), item('c', '2026-11-05', '')];
      expect(store.days, ['2026-11-03', '2026-11-05']);
    });

    test('엽서 목록은 사진이 있는 일정만 날짜·시간순, 시간 없는 엽서는 그날 끝', () {
      Postcard card() => Postcard(media: [photo('x.jpg')]);
      store.items = [
        item('lateNoTime', '2026-11-04', '', card: card()),
        item('empty', '2026-11-03', '10:00', card: Postcard()),
        item('second', '2026-11-04', '09:00', card: card()),
        item('first', '2026-11-03', '20:00', card: card()),
        item('noCard', '2026-11-03', '08:00'),
      ];
      expect(store.cards.map((e) => e.id), ['first', 'second', 'lateNoTime']);
    });
  });

  group('날짜 계산', () {
    setUp(() {
      store.items = [item('a', '2026-11-03', ''), item('b', '2026-11-05', ''), item('c', '2026-11-06', '')];
    });

    test('여행 전에는 첫날', () => expect(store.startDay(DateTime(2026, 10, 1)), '2026-11-03'));
    test('여행 후에는 마지막 날', () => expect(store.startDay(DateTime(2026, 12, 1)), '2026-11-06'));
    test('여행 중 일정 있는 날은 그날', () => expect(store.startDay(DateTime(2026, 11, 5)), '2026-11-05'));
    test('여행 중 일정 없는 날은 다음 일정 있는 날', () => expect(store.startDay(DateTime(2026, 11, 4)), '2026-11-05'));
    test('일정도 기간도 없으면 오늘', () {
      store.items = [];
      expect(store.startDay(DateTime(2026, 11, 4)), '2026-11-04');
    });
    test('일정 없이 기간만 있으면 첫날, 여행 중이면 오늘', () {
      store.items = [];
      store.trip
        ..startDay = '2026-12-20'
        ..endDay = '2026-12-24';
      expect(store.startDay(DateTime(2026, 11, 4)), '2026-12-20');
      expect(store.startDay(DateTime(2026, 12, 22)), '2026-12-22');
      expect(store.startDay(DateTime(2026, 12, 30)), '2026-12-20');
    });
  });

  group('그날 처음 보여줄 일정', () {
    test('아직 끝내지 않은 첫 일정', () {
      store.items = [item('a', 'd', '09:00', done: true), item('b', 'd', '10:00'), item('c', 'd', '11:00')];
      expect(store.startIndex('d'), 1);
    });
    test('모두 끝냈으면 마지막 일정', () {
      store.items = [item('a', 'd', '09:00', done: true), item('b', 'd', '10:00', done: true)];
      expect(store.startIndex('d'), 1);
    });
    test('일정이 없으면 0', () => expect(store.startIndex('d'), 0));
  });

  group('DB에 남는지', () {
    Future<TripStore> reopen() async {
      await store.flush();
      return TripStore.open(repo, tripId: 't1');
    }

    test('추가한 일정은 다시 열어도 있고, 입력 순서가 이어진다', () async {
      store.add(item('a', '2026-11-05', '10:00'));
      store.add(item('b', '2026-11-05', '10:00'));
      final again = await reopen();
      expect(again.itemsOf('2026-11-05').map((e) => (e.id, e.order)), [('a', 1), ('b', 2)]);
    });

    test('고친 일정과 엽서가 남는다', () async {
      final it = item('a', '2026-11-05', '10:00');
      store.add(it);
      it
        ..text = '바뀐 일정'
        ..done = true
        ..card = Postcard(memo: '메모', media: [photo('media/a.jpg')]);
      store.update(it);
      final got = (await reopen()).items.single;
      expect((got.text, got.done, got.card!.memo, got.card!.media.single.path), ('바뀐 일정', true, '메모', 'media/a.jpg'));
    });

    test('지운 일정은 다시 열면 없다', () async {
      final it = item('a', '2026-11-05', '10:00');
      store.add(it);
      store.remove(it);
      expect((await reopen()).items, isEmpty);
    });

    test('꾸미기가 남는다', () async {
      store.setTheme(TripTab.collage, TabTheme(accent: const Color(0xFFFF3B30), mode: BgMode.color, color: const Color(0xFF1C1C1E)));
      final again = await reopen();
      final t = again.themes[TripTab.collage]!;
      expect((t.accent, t.mode, t.color, t.isDark), (const Color(0xFFFF3B30), BgMode.color, const Color(0xFF1C1C1E), true));
      expect(again.themes[TripTab.schedule]!.mode, BgMode.none);
    });
  });

  test('여행이 하나도 없으면 빈 여행을 만들어 연다', () async {
    final r = memoryRepo();
    final s = await TripStore.open(r);
    expect((await r.trips()).single.id, s.trip.id);
    await r.db.close();
  });
}
