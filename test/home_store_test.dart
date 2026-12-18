import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/media_files.dart';
import 'package:stamply/state/home_store.dart';

import 'helpers.dart';

Postcard card() => Postcard(media: [photo('media/a.jpg')]);

TripSummary summary(String id, {int order = 0}) => TripSummary(trip: Trip(id: id, title: id, sortOrder: order), postcardCount: 0, itemCount: 0, covers: const []);

void main() {
  group('여행 요약', () {
    test('엽서 수와 표지는 사진 있는 엽서만, 날짜·시간순', () {
      final s = TripSummary.of(Trip(id: 't1', title: 'Sapporo'), [
        item('late', '2026-11-05', '09:00', card: card()),
        item('empty', '2026-11-03', '08:00', card: Postcard(memo: '사진 없음')),
        item('plan', '2026-11-03', '07:00'),
        item('early', '2026-11-03', '20:00', card: card()),
      ]);
      expect(s.postcardCount, 2);
      expect(s.covers.map((e) => e.id), ['early', 'late']);
      expect(s.isPlanOnly, isFalse);
    });

    test('기간은 여행에 정한 날짜가 먼저, 없으면 일정 날짜', () {
      final items = [item('a', '2026-11-04', ''), item('b', '2026-11-02', '')];
      expect(
        (TripSummary.of(Trip(id: 't', title: 't'), items).firstDay, TripSummary.of(Trip(id: 't', title: 't'), items).lastDay),
        ('2026-11-02', '2026-11-04'),
      );
      final fixed = TripSummary.of(Trip(id: 't', title: 't', startDay: '2026-11-01', endDay: '2026-11-09'), items);
      expect((fixed.firstDay, fixed.lastDay), ('2026-11-01', '2026-11-09'));
    });

    test('일정이 없는 여행은 빈 폴더(계획만)', () {
      final s = TripSummary.of(Trip(id: 't', title: 'Lisbon'), []);
      expect((s.postcardCount, s.covers.length, s.isPlanOnly, s.firstDay), (0, 0, true, null));
    });

    group('폴더에 꽂힌 사진', () {
      MediaItem video(String p) => MediaItem(path: p, kind: MediaKind.video, aspect: 1);
      List<String> paths(List<MediaItem> l) => [for (final m in l) m.path];
      final a = photo('a'), b = photo('b'), c = photo('c'), d = photo('d');

      test('영상과 겹치는 사진을 빼고 앞에서 3장', () {
        expect(paths(TripSummary.folderPhotos([a, video('v'), a, b, c, d])), ['a', 'b', 'c']);
      });

      test('보던 엽서는 첫 자리, 나머지는 원래 순서로', () {
        expect(paths(TripSummary.folderPhotos([a, b, c, d], focus: d)), ['d', 'a', 'b']);
        expect(paths(TripSummary.folderPhotos([a, b, c], focus: a)), ['a', 'b', 'c']);
        expect(paths(TripSummary.folderPhotos([a, b], focus: b)), ['b', 'a']);
        expect(paths(TripSummary.folderPhotos([a], focus: a)), ['a']);
        expect(paths(TripSummary.folderPhotos([a, video('v')], focus: video('v'))), ['v', 'a']);
      });

      test('보던 사진이 엽서에서 지워졌으면 원래대로', () {
        final items = [
          item('x', '2026-11-03', '09:00', card: Postcard(media: [a, b])),
          item('y', '2026-11-04', '09:00', card: Postcard(media: [c])),
        ];
        final s = TripSummary.of(Trip(id: 't', title: 't'), items, focus: 'c');
        expect(paths(s.photos), ['c', 'a', 'b']);
        expect(s.focusPath, 'c');
        final gone = TripSummary.of(Trip(id: 't', title: 't'), items, focus: 'zz');
        expect(paths(gone.photos), ['a', 'b', 'c']);
        expect(gone.focusPath, isNull);
      });
    });

    test('표지는 많으면 처음·가운데·마지막', () {
      expect(TripSummary.pickCovers([1, 2]), [1, 2]);
      expect(TripSummary.pickCovers([1, 2, 3, 4, 5, 6, 7]), [1, 4, 7]);
      expect(TripSummary.pickCovers([1, 2, 3, 4]), [1, 3, 4]);
    });
  });

  test('여행 순서: 먼저 만든 여행이 앞', () {
    final sorted = sortTrips([summary('c', order: 2), summary('a'), summary('b', order: 1)]);
    expect(sorted.map((s) => s.trip.id), ['a', 'b', 'c']);
  });

  group('다녀온 나라', () {
    test('끝낸 일정이 있으면 여행 나라, 장소 나라도 함께, 날짜는 처음 끝낸 날', () {
      final trip = Trip(id: 't', title: 'Europe', country: 'FR');
      final rome = item('r', '2026-05-03', '10:00')
        ..done = true
        ..placeInfo = const Place(name: '콜로세움', placeId: 'p', lat: 41.9, lng: 12.5, countryCode: 'it');
      final paris = item('p', '2026-05-01', '10:00')..done = true;
      final later = item('l', '2026-05-05', '10:00')..done = true;
      expect(visitedCountries(trip, [rome, later, paris]), {'FR': '2026-05-01', 'IT': '2026-05-03'});
    });

    test('여러 나라 여행: 대표 나라는 바로, 다른 나라는 그 나라 일정을 끝내거나 여행을 마치면', () {
      final trip = Trip(id: 't', title: 'Europe', destinations: const [Destination('IT', 'IT-milan'), Destination('FR'), Destination('ES')]);
      final duomo = item('d', '2026-05-01', '10:00')..done = true;
      final louvre = item('l', '2026-05-03', '10:00')
        ..done = true
        ..placeInfo = const Place(name: 'Louvre', placeId: 'p', lat: 48.8, lng: 2.3, countryCode: 'FR');
      final plan = item('m', '2026-05-06', '10:00');
      expect(visitedCountries(trip, [duomo, louvre, plan]), {'IT': '2026-05-01', 'FR': '2026-05-03'});
      plan.done = true;
      expect(visitedCountries(trip, [duomo, louvre, plan]), {'IT': '2026-05-01', 'FR': '2026-05-03', 'ES': '2026-05-06'});
    });

    test('계획만 있으면 아무 나라도 없다', () {
      expect(visitedCountries(Trip(id: 't', title: 'Jeju', country: 'KR'), [item('a', '2026-12-19', '10:00')]), isEmpty);
    });
  });

  group('HomeStore', () {
    late TripRepository repo;
    setUp(() => repo = memoryRepo());
    tearDown(() => repo.db.close());

    test('새 여행을 만들면 목록에 생기고 다시 열어도 남는다', () async {
      await repo.saveTrip(Trip(id: 't1', title: 'Sapporo', startDay: '2026-11-03', endDay: '2026-11-06'));
      await repo.saveItem(item('i', '2026-11-03', '10:00', card: card()));
      final home = await HomeStore.open(repo);
      final trip = await home.create(title: '  Lisbon ', startDay: '2027-03-01', endDay: '2027-03-05');
      expect(trip.title, 'Lisbon');
      expect(home.trips.map((s) => (s.trip.title, s.postcardCount)), [('Sapporo', 1), ('Lisbon', 0)]);

      final again = await HomeStore.open(repo);
      expect(again.trips.last.trip.startDay, '2027-03-01');
      final store = await again.openTrip(trip.id);
      expect((store.trip.title, store.items.length, store.startDay(DateTime(2026, 11, 12))), ('Lisbon', 0, '2027-03-01'));
    });

    test('엽서 배경 여행에서 보던 사진은 폴더 첫 자리에 꽂히고 다시 켜도 남는다', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
      await repo.saveItem(item('i', '2026-11-03', '10:00', card: Postcard(media: [photo('media/a.jpg'), photo('media/b.jpg'), photo('media/c.jpg')])));
      final home = await HomeStore.open(repo, prefs: prefs);
      home.setFocus('t1', 'media/c.jpg');
      await home.load();
      expect(home.trips.single.photos.map((m) => m.path), ['media/c.jpg', 'media/a.jpg', 'media/b.jpg']);

      final again = await HomeStore.open(repo, prefs: prefs);
      expect(again.trips.single.focusPath, 'media/c.jpg');
      again.setFocus('t1', null);
      await again.load();
      expect(again.trips.single.photos.map((m) => m.path), ['media/a.jpg', 'media/b.jpg', 'media/c.jpg']);
    });

    test('폴더 메뉴: 이름·목적지를 바꾸면 저장되고, 빈 이름은 무시한다', () async {
      await repo.saveTrip(Trip(id: 't1', title: 'Sapporo', country: 'JP', city: 'JP-sapporo'));
      final home = await HomeStore.open(repo);
      await home.rename('t1', '  Hokkaido ');
      await home.rename('t1', '   ');
      await home.setDestinations('t1', const [Destination('FR'), Destination('IT', 'IT-milan')]);
      final again = await HomeStore.open(repo);
      final t = again.trips.single.trip;
      expect((t.title, t.country, t.city), ('Hokkaido', 'FR', null));
      expect(t.destinations, const [Destination('FR'), Destination('IT', 'IT-milan')]);
      expect(t.countries, ['FR', 'IT']);
    });

    test('폴더 메뉴: 삭제하면 여행과 일정이 사라지고 복사해 둔 사진 파일도 지운다', () async {
      final docs = await Directory.systemTemp.createTemp('stamply_del');
      addTearDown(() => docs.delete(recursive: true));
      final files = MediaFiles(docs.path);
      await File('${docs.path}/media/a.jpg').create(recursive: true);
      await File('${docs.path}/media/keep.jpg').create(recursive: true);
      await repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
      await repo.saveTrip(Trip(id: 't2', title: 'Lisbon', sortOrder: 1));
      await repo.saveItem(item('i', '2026-11-03', '10:00', card: card()));
      await repo.saveItem(TripItem(id: 'j', tripId: 't2', day: '2026-11-04', text: 'x', card: Postcard(media: [photo('media/keep.jpg')])));
      final home = await HomeStore.open(repo, files: files);
      await home.delete('t1');
      expect(home.trips.map((s) => s.trip.id), ['t2']);
      expect(await repo.items('t1'), isEmpty);
      expect(File('${docs.path}/media/a.jpg').existsSync(), isFalse);
      expect(File('${docs.path}/media/keep.jpg').existsSync(), isTrue);
    });
  });
}
