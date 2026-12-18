import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/database.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';

import 'helpers.dart';

void main() {
  test('1단계 DB(스키마 1)를 열면 엽서에 layers 칸이 생기고 기존 데이터는 남는다', () async {
    final v1 = File('test/fixtures/schema_v1.sql').readAsStringSync();
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      final sql = v1.split('\n').where((l) => !l.trimLeft().startsWith('--')).join('\n');
      for (final stmt in sql.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty)) {
        raw.execute(stmt);
      }
      raw.execute("INSERT INTO trips VALUES ('t1', 'Sapporo', '2026-11-03', '2026-11-06', 0, 0, 0)");
      raw.execute("INSERT INTO trip_items VALUES ('i1', 't1', '2026-11-05', '12:30', '회전초밥', '', '', 1, 1, 0)");
      raw.execute("INSERT INTO postcards VALUES ('i1', '접시가 계속', 0)");
      raw.execute("INSERT INTO media_items VALUES ('i1#0', 'i1', 0, 'assets/sample/sushi.mp4', 'video', 1.3333, 1, 0)");
      raw.execute('PRAGMA user_version = 1');
    }));
    final repo = TripRepository(db);

    final it = (await repo.items('t1')).single;
    expect((it.text, it.card!.memo, it.card!.layers, it.card!.media.single.kind), ('회전초밥', '접시가 계속', null, MediaKind.video));

    // 스키마 5: 예전 기록은 모두 '아직 서버로 안 보낸 변경'이 된다(처음 로그인할 때 계정에 합칠 수 있게)
    final outbox = await db.select(db.syncOutbox).get();
    expect({for (final o in outbox) '${o.entity}:${o.key}'}, {'trip:t1', 'item:i1', 'postcard:i1'});

    it.card!.layers = [TextLayer(id: 't', text: '맛있다', color: const Color(0xFF000000))];
    await repo.saveItem(it);
    expect(((await repo.items('t1')).single.card!.layers!.single as TextLayer).text, '맛있다');

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 7);
    await db.close();
  });

  test('예전 빌드를 덮어 설치해 버전만 5로 돌아간 DB도 열리고, 도시는 그대로 남는다', () async {
    final dir = Directory.systemTemp.createTempSync('stamply_v6');
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    await TripRepository(db).saveTrip(Trip(id: 't1', title: 'Osaka', country: 'JP', city: 'JP-osaka'));
    await db.customStatement('PRAGMA user_version = 5');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    expect((await TripRepository(db).trips()).single.city, 'JP-osaka');
    expect((await db.customSelect('PRAGMA user_version').getSingle()).data.values.first, 7);
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('스키마 6 DB를 열면 목적지 칸이 생기고, 예전 나라·도시가 첫 목적지로 읽힌다', () async {
    final dir = Directory.systemTemp.createTempSync('stamply_v7');
    final file = File('${dir.path}/db.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    await TripRepository(db).saveTrip(Trip(id: 't1', title: 'Osaka', country: 'JP', city: 'JP-osaka'));
    // 스키마 6처럼 목적지 칸을 없앤다
    await db.customStatement('ALTER TABLE trips DROP COLUMN destinations');
    await db.customStatement('PRAGMA user_version = 6');
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    final repo = TripRepository(db);
    expect((await repo.trips()).single.destinations, const [Destination('JP', 'JP-osaka')]);
    final t = (await repo.trips()).single..destinations = const [Destination('IT', 'IT-milan'), Destination('FR')];
    await repo.saveTrip(t);
    final again = (await repo.trips()).single;
    expect(again.destinations, const [Destination('IT', 'IT-milan'), Destination('FR')]);
    expect((again.country, again.city), ('IT', 'IT-milan'));
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('2단계 DB(스키마 2)를 열면 일정에 장소 칸이 생기고, 고른 장소를 저장할 수 있다', () async {
    final v2 = File('test/fixtures/schema_v2.sql').readAsStringSync();
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      final sql = v2.split('\n').where((l) => !l.trimLeft().startsWith('--')).join('\n');
      for (final stmt in sql.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty)) {
        raw.execute(stmt);
      }
      raw.execute("INSERT INTO trips VALUES ('t1', 'Sapporo', NULL, NULL, 0, 0, 0)");
      raw.execute("INSERT INTO trip_items VALUES ('i1', 't1', '2026-11-05', '16:00', '운하 산책', '오타루 운하', '', 0, 1, 0)");
      raw.execute('PRAGMA user_version = 2');
    }));
    final repo = TripRepository(db);
    final it = (await repo.items('t1')).single;
    expect((it.place, it.placeInfo), ('오타루 운하', null));

    it.placeInfo = const Place(name: '오타루 운하', placeId: 'ChIJ-otaru', lat: 43.199, lng: 141.0006, countryCode: 'JP', address: 'Otaru');
    await repo.saveItem(it);
    expect((await repo.items('t1')).single.placeInfo, it.placeInfo);

    // 직접 적은 장소로 바꾸면 고른 장소 정보는 지운다
    it
      ..place = '편의점'
      ..placeInfo = null;
    await repo.saveItem(it);
    expect((await repo.items('t1')).single.placeInfo, isNull);

    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 7);
    await db.close();
  });

  test('레이어를 저장하고 읽으면 순서와 값이 같다', () async {
    final repo = memoryRepo();
    await repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
    final card = Postcard(media: [photo('media/a.jpg')], layers: [
      MediaLayer(id: 'm', path: 'media/a.jpg', scale: 1.4),
      StrokeLayer(id: 's', color: const Color(0xFFFF3B30), width: .02, points: const [Offset(.1, .1), Offset(.2, .3)]),
      StickerLayer(id: 'k', sticker: 'stamp', rotation: .3),
    ]);
    await repo.saveItem(item('i', 'd', '', card: card));
    final got = (await repo.items('t1')).single.card!.layers!;
    expect(got.map((l) => l.id), ['m', 's', 'k']);
    expect((got[0] as MediaLayer).scale, 1.4);
    expect((got[1] as StrokeLayer).points.last, const Offset(.2, .3));
    await repo.db.close();
  });
}
