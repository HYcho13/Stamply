import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/database.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/media_files.dart';
import 'package:stamply/sync/local_sync.dart';
import 'package:stamply/sync/remote.dart';
import 'package:stamply/state/sample_data.dart';
import 'package:stamply/sync/supabase_remote.dart';
import 'package:stamply/sync/sync_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'helpers.dart';

/// 메모리 서버: supabase/migrations의 규칙(마지막 수정 우선, server_at, 멤버만 읽고 쓰기)을 흉내 낸다
class FakeServer {
  final tables = <String, Map<String, Map<String, dynamic>>>{'trips': {}, 'trip_items': {}, 'postcards': {}, 'tab_themes': {}};
  final members = <String, Map<String, String>>{}; // tripId → userId → role
  final files = <String, Uint8List>{};
  var _tick = DateTime.utc(2026, 1, 1);

  String _now() => (_tick = _tick.add(const Duration(milliseconds: 1))).toIso8601String();

  static String keyOf(String table, Map<String, dynamic> r) => switch (table) {
        'postcards' => r['item_id'] as String,
        'tab_themes' => '${r['trip_id']}|${r['tab']}',
        _ => r['id'] as String,
      };

  void join(String tripId, String userId) => members[tripId]![userId] = 'editor';
}

class FakeRemote implements SyncRemote {
  FakeRemote(this.server, this.userId);
  final FakeServer server;
  @override
  final String userId;
  int uploads = 0;

  bool _member(String tripId) => server.members[tripId]?.containsKey(userId) ?? false;

  @override
  Future<List<Membership>> memberships() async => [
        for (final e in server.members.entries)
          if (e.value.containsKey(userId))
            Membership(tripId: e.key, role: e.value[userId]!, ownerId: server.members[e.key]!.entries.firstWhere((x) => x.value == 'owner').key),
      ];

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict, bool partial = false}) async {
    for (final r in rows) {
      final t = server.tables[table]!;
      final k = FakeServer.keyOf(table, r);
      final old = t[k];
      final tripId = (table == 'trips' ? r['id'] : r['trip_id']) as String;
      if (table == 'trips' && old == null) {
        expect(r['owner_id'], userId, reason: '새 여행은 내 것으로만 올린다');
        server.members[tripId] = {userId: 'owner'};
      } else {
        expect(_member(tripId), isTrue, reason: '멤버만 쓴다: $table $k');
      }
      if (old != null && DateTime.parse(r['updated_at'] as String).isBefore(DateTime.parse(old['updated_at'] as String))) continue;
      t[k] = {...?old, ...Map<String, dynamic>.from(r), 'server_at': server._now()};
      if (table == 'trips' && old != null) t[k]!['owner_id'] = old['owner_id'];
    }
  }

  @override
  Future<List<Map<String, dynamic>>> pull(String table, List<String> tripIds, {DateTime? since}) async {
    final out = <Map<String, dynamic>>[];
    for (final r in server.tables[table]!.values) {
      final tripId = (table == 'trips' ? r['id'] : r['trip_id']) as String;
      if (!tripIds.contains(tripId) || !_member(tripId)) continue;
      if (since != null && !DateTime.parse(r['server_at'] as String).isAfter(since)) continue;
      out.add(Map<String, dynamic>.from(r));
    }
    out.sort((a, b) => (a['server_at'] as String).compareTo(b['server_at'] as String));
    return out;
  }

  @override
  Future<void> leaveTrip(String tripId) async => server.members[tripId]?.remove(userId);

  @override
  Future<void> upload(String object, Uint8List bytes) async {
    expect(_member(object.split('/').first), isTrue);
    uploads++;
    server.files[object] = bytes;
  }

  @override
  Future<Uint8List?> download(String object) async => server.files[object];
}

/// 기기 하나: 자기 DB, 문서 폴더, 시계
class Device {
  Device(this.name) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('stamply_$name');
    files = MediaFiles(dir.path);
    repo = TripRepository(AppDatabase(NativeDatabase.memory()), clock: () => now);
    local = LocalSync(repo.db);
  }
  final String name;
  late final Directory dir;
  late final MediaFiles files;
  late final TripRepository repo;
  late final LocalSync local;
  DateTime now = DateTime(2026, 12, 1, 9);
  int _id = 0;

  void tick([int seconds = 5]) => now = now.add(Duration(seconds: seconds));

  Future<SyncReport> sync(FakeRemote r) => SyncEngine(local: local, remote: r, files: files, newId: (p) => '$p-$name-${_id++}').run();

  Future<String> writeFile(String rel, String content) async {
    final f = File(files.resolve(rel));
    await f.parent.create(recursive: true);
    await f.writeAsString(content);
    return rel;
  }

  Future<void> close() async {
    await repo.db.close();
    dir.deleteSync(recursive: true);
  }
}

void main() {
  late FakeServer server;
  late Device a, b;
  setUp(() {
    server = FakeServer();
    a = Device('a');
    b = Device('b');
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test('로그인 전에 쓴 여행·일정·엽서·사진이 처음 맞출 때 모두 올라가고, 다른 기기에서 그대로 받는다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: 'Sapporo', country: 'JP', city: 'JP-sapporo'));
    final p = await a.writeFile('media/m_1.jpg', 'photo-bytes');
    await a.repo.saveItem(item('i1', '2026-11-05', '12:30', card: Postcard(memo: '접시가 계속', media: [photo(p), photo('assets/sample/x.jpg', asset: true)])));
    await a.repo.saveTheme('t1', 'schedule', TabTheme(accent: const Color(0xFF007AFF), mode: BgMode.color));
    expect((await a.local.pending()).length, 4);

    final up = await a.sync(FakeRemote(server, 'u1'));
    expect(up.pushed, 4);
    expect(await a.local.pending(), isEmpty);
    expect((await a.repo.trips()).single.ownerId, 'u1');
    expect(server.files.keys, ['t1/m_1.jpg'], reason: '앱에 든 예시 파일은 올리지 않는다');

    final down = await b.sync(FakeRemote(server, 'u1'));
    expect(down.changedTrips, {'t1'});
    expect(down.files, 1);
    expect((await b.repo.trips()).single.city, 'JP-sapporo');
    final it = (await b.repo.items('t1')).single;
    expect((it.time, it.card!.memo), ('12:30', '접시가 계속'));
    expect(it.card!.media.map((m) => m.path), ['media/m_1.jpg', 'assets/sample/x.jpg']);
    expect(File(b.files.resolve('media/m_1.jpg')).readAsStringSync(), 'photo-bytes');
    expect((await b.repo.themes('t1'))['schedule']!.accent, const Color(0xFF007AFF));
    expect(await b.local.pending(), isEmpty, reason: '받은 기록은 다시 올리지 않는다');
  });

  test('같은 일정을 두 기기에서 고치면 나중에 고친 쪽이 양쪽에 남는다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
    await a.repo.saveItem(item('i1', '2026-11-05', '10:00'));
    await a.sync(FakeRemote(server, 'u1'));
    await b.sync(FakeRemote(server, 'u1'));

    final ia = (await a.repo.items('t1')).single..text = 'A가 고침';
    final ib = (await b.repo.items('t1')).single..text = 'B가 고침';
    a.tick(10);
    await a.repo.saveItem(ia);
    b.tick(20); // B가 더 나중
    await b.repo.saveItem(ib);

    await b.sync(FakeRemote(server, 'u1')); // 나중 것이 먼저 올라가도
    await a.sync(FakeRemote(server, 'u1')); // 먼저 고친 A는 서버에서 무시되고, B 것을 받는다
    await b.sync(FakeRemote(server, 'u1'));
    expect((await a.repo.items('t1')).single.text, 'B가 고침');
    expect((await b.repo.items('t1')).single.text, 'B가 고침');
  });

  test('보내지 않은 기기 변경이 더 새것이면, 받은 오래된 기록이 덮어쓰지 않는다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: '처음'));
    await a.sync(FakeRemote(server, 'u1'));
    await b.sync(FakeRemote(server, 'u1'));
    a.tick();
    await a.repo.saveTrip(Trip(id: 't1', title: 'A 제목', ownerId: 'u1'));
    await a.sync(FakeRemote(server, 'u1'));
    b.tick(30);
    await b.repo.saveTrip(Trip(id: 't1', title: 'B 제목', ownerId: 'u1')); // 아직 안 보냄, 더 새것
    // B는 받기만 해도(push 전에 pull하는 경우를 흉내) 자기 변경을 지킨다
    final applied = await b.local.applyTrip(Map<String, dynamic>.from(server.tables['trips']!['t1']!));
    expect(applied, isFalse);
    expect((await b.repo.trips()).single.title, 'B 제목');
    await b.sync(FakeRemote(server, 'u1'));
    await a.sync(FakeRemote(server, 'u1'));
    expect((await a.repo.trips()).single.title, 'B 제목');
  });

  test('일정·엽서를 지우면 다른 기기에서도 지워진다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: 'Sapporo'));
    await a.repo.saveItem(item('i1', 'd', '', card: Postcard(memo: 'x')));
    await a.repo.saveItem(item('i2', 'd', '', card: Postcard(memo: 'y')));
    await a.sync(FakeRemote(server, 'u1'));
    await b.sync(FakeRemote(server, 'u1'));
    expect((await b.repo.items('t1')).length, 2);

    a.tick();
    await a.repo.deleteItem('i1');
    final i2 = (await a.repo.items('t1')).firstWhere((e) => e.id == 'i2')..card = null;
    await a.repo.saveItem(i2);
    await a.sync(FakeRemote(server, 'u1'));
    await b.sync(FakeRemote(server, 'u1'));
    final left = await b.repo.items('t1');
    expect(left.map((e) => (e.id, e.card)), [('i2', null)]);
  });

  test('친구가 초대받아 들어오면 여행을 받고, 서로 고친 내용이 오간다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: '같이 가는 오사카'));
    await a.repo.saveItem(item('i1', '2026-12-24', '18:00'));
    final ra = FakeRemote(server, 'u1'), rb = FakeRemote(server, 'u2');
    await a.sync(ra);

    expect((await b.sync(rb)).changedTrips, isEmpty, reason: '초대 전에는 보이지 않는다');
    server.join('t1', 'u2');
    await b.sync(rb);
    final t = (await b.repo.trips()).single;
    expect((t.title, t.ownerId), ('같이 가는 오사카', 'u1'));

    b.tick(60);
    await b.repo.saveItem(item('i2', '2026-12-24', '20:00')..text = '친구가 넣은 일정');
    await b.sync(rb);
    await a.sync(ra);
    expect((await a.repo.items('t1')).map((e) => e.text).toSet(), {'i1', '친구가 넣은 일정'});
  });

  test('함께 쓰던 친구가 여행을 지우면 나가기만 하고, 만든 사람의 여행은 남는다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: '여행'));
    final ra = FakeRemote(server, 'u1'), rb = FakeRemote(server, 'u2');
    await a.sync(ra);
    server.join('t1', 'u2');
    await b.sync(rb);

    b.tick();
    await b.repo.deleteTrip('t1');
    await b.sync(rb);
    expect(server.members['t1']!.keys, ['u1']);
    expect(server.tables['trips']!['t1']!['deleted_at'], isNull);
    expect(await b.repo.trips(), isEmpty);
    await a.sync(ra);
    expect((await a.repo.trips()).single.id, 't1');
  });

  test('만든 사람이 여행을 지우면 함께 쓰던 친구 기기에서도 사라진다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: '여행'));
    final ra = FakeRemote(server, 'u1'), rb = FakeRemote(server, 'u2');
    await a.sync(ra);
    server.join('t1', 'u2');
    await b.sync(rb);
    expect(await b.repo.trips(), isNotEmpty);

    a.tick();
    await a.repo.deleteTrip('t1');
    await a.sync(ra);
    expect(server.tables['trips']!['t1']!['deleted_at'], isNotNull);
    await b.sync(rb);
    expect(await b.repo.trips(), isEmpty);
  });

  test('다른 계정의 여행이 기기에 남아 있으면 새 여행으로 떼어 내서 지금 계정에 올린다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: 'u1의 여행'));
    final p = await a.writeFile('media/m_9.jpg', 'x');
    await a.repo.saveItem(item('i1', 'd', '', card: Postcard(media: [photo(p)])));
    await a.sync(FakeRemote(server, 'u1')); // u1로 올림 → 로그아웃하며 기기에 남김
    await a.local.resetMeta();

    final r2 = FakeRemote(server, 'u2');
    final rep = await a.sync(r2);
    final trips = await a.repo.trips();
    expect(trips.single.id, isNot('t1'));
    expect((trips.single.title, trips.single.ownerId), ('u1의 여행', 'u2'));
    final it = (await a.repo.items(trips.single.id)).single;
    expect(it.id, isNot('i1'));
    expect(it.card!.media.single.path, 'media/m_9.jpg');
    expect(rep.changedTrips, contains('t1'));
    expect(server.members[trips.single.id], {'u2': 'owner'});
    expect(server.files.keys, containsAll(['t1/m_9.jpg', '${trips.single.id}/m_9.jpg']));
    expect(server.tables['trips']!['t1']!['deleted_at'], isNull, reason: 'u1의 서버 여행은 건드리지 않는다');
  });

  test('올린 파일은 다시 올리지 않는다', () async {
    await a.repo.saveTrip(Trip(id: 't1', title: 'x'));
    final p = await a.writeFile('media/m_1.jpg', 'x');
    final it = item('i1', 'd', '', card: Postcard(media: [photo(p)]));
    await a.repo.saveItem(it);
    final r = FakeRemote(server, 'u1');
    await a.sync(r);
    a.tick();
    it.card!.memo = '메모만 바꿈';
    await a.repo.saveItem(it);
    await a.sync(r);
    expect(r.uploads, 1);
  });

  test('행 속 파일 경로를 찾는다(엽서 사진, 우표, 레이어·꾸미기 JSON 속 스티커, 앱에 든 파일 제외)', () {
    expect(
      SyncEngine.filesIn({
        'stamp_path': 'media/stamp_1.jpg',
        'media': [
          {'path': 'media/a.jpg', 'isAsset': false},
          {'path': 'assets/sample/b.jpg', 'isAsset': true},
        ],
        'deco': '{"items":[{"k":"sticker","src":"media/sticker_2.png"}]}',
        'data': {'imagePath': 'media/bg.jpg', 'extra': null},
        'title': '일반 글자',
      }),
      {'media/stamp_1.jpg', 'media/a.jpg', 'media/sticker_2.png', 'media/bg.jpg'},
    );
  });

  test('앱을 지웠다 다시 깔면: 새로 들어간 예시 여행을 치우고 계정에 있던 여행을 그대로 받는다', () async {
    // 예전 기기: 예시 여행을 고쳐 쓰고 내 여행도 만들어 계정에 올렸다
    await a.repo.saveTrip(sampleTripInfo());
    await a.repo.saveItems(sampleTrip());
    a.tick(600);
    final first = (await a.repo.items(sampleTripId)).first;
    await a.repo.saveItem(first..text = '고친 일정');
    await a.repo.saveTrip(Trip(id: 't1', title: 'Osaka', country: 'JP'));
    await a.local.enqueueUnlinked();
    await a.sync(FakeRemote(server, 'u1'));

    // 다시 깐 기기: 첫 실행에 예시 여행이 새로 들어갔다(더 나중 시각)
    b.now = DateTime(2026, 12, 9, 9);
    await b.repo.saveTrip(sampleTripInfo());
    await b.repo.saveItems(sampleTrip());
    await b.repo.saveTrip(sampleJejuInfo());
    await b.repo.saveItems(sampleJeju());
    final cloud = {for (final m in await FakeRemote(server, 'u1').memberships()) m.tripId};
    final drop = await b.local.disposableSamples(const {sampleTripId, sampleJejuId}, cloud);
    expect(drop, {sampleTripId, sampleJejuId}, reason: '계정에 있는 예시는 계정 쪽, 손대지 않은 예시는 치운다');
    await b.local.dropTrips(drop);
    expect(await b.local.hasUnlinked(), isFalse, reason: '물어볼 것 없이 계정 데이터를 받는다');
    await b.sync(FakeRemote(server, 'u1'));

    expect({for (final t in await b.repo.trips()) t.id}, {sampleTripId, 't1'});
    expect((await b.repo.items(sampleTripId)).first.text, '고친 일정', reason: '새 예시가 고친 여행을 덮어쓰지 않는다');
  });

  test('손댄 예시 여행은 계정에 없으면 남긴다', () async {
    await a.repo.saveTrip(sampleTripInfo());
    await a.repo.saveItems(sampleTrip());
    await a.repo.saveTrip(sampleJejuInfo());
    a.tick(600);
    await a.repo.saveItems(sampleJeju());
    expect(await a.local.disposableSamples(const {sampleTripId, sampleJejuId}, const {}), {sampleTripId});
  });

  test('서버에 아직 없는 칸 이름을 오류 문구에서 찾는다', () {
    expect(SupabaseRemote.missingColumn(const PostgrestException(message: "Could not find the 'city' column of 'trips' in the schema cache", code: 'PGRST204')), 'city');
    expect(SupabaseRemote.missingColumn(const PostgrestException(message: 'column trips.city does not exist', code: '42703')), 'city');
    expect(SupabaseRemote.missingColumn(const PostgrestException(message: 'permission denied', code: '42501')), isNull);
  });
}
