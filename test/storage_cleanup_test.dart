import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/sync/storage_cleanup.dart';

import 'helpers.dart';
import 'sync_engine_test.dart' show Device, FakeRemote, FakeServer;

/// 저장소 목록·삭제까지 흉내 내는 서버
class FakeStorage extends FakeRemote implements StorageAdmin {
  FakeStorage(super.server, super.userId, this.clock);
  final DateTime Function() clock;
  final created = <String, DateTime>{};

  @override
  Future<void> upload(String object, Uint8List bytes) async {
    await super.upload(object, bytes);
    created[object] = clock();
  }

  @override
  Future<List<StoredFile>> listFiles(String tripId) async => [
        for (final o in server.files.keys)
          if (o.startsWith('$tripId/')) StoredFile(o.substring(tripId.length + 1), created[o]),
      ];

  @override
  Future<void> removeFiles(List<String> objects) async {
    for (final o in objects) {
      expect(server.members[o.split('/').first]?[userId], 'owner', reason: '내 여행 파일만 지운다');
      server.files.remove(o);
    }
  }

  @override
  Future<List<String>> deletedOwnTrips() async => [
        for (final r in server.tables['trips']!.values)
          if (r['owner_id'] == userId && r['deleted_at'] != null) r['id'] as String,
      ];
}

void main() {
  late FakeServer server;
  late Device a, b;
  var now = DateTime.utc(2026, 12, 1);
  setUp(() {
    server = FakeServer();
    a = Device('a');
    b = Device('b');
    now = DateTime.utc(2026, 12, 1);
  });
  tearDown(() async {
    await a.close();
    await b.close();
  });

  test('엽서에서 뺀 사진은 하루가 지나면 서버에서도 지우고, 쓰는 사진과 새 사진은 남긴다', () async {
    final ra = FakeStorage(server, 'ua', () => now);
    await a.repo.saveTrip(Trip(id: 't1', title: 'Tokyo'));
    final keep = await a.writeFile('media/keep.jpg', 'k');
    final drop = await a.writeFile('media/drop.jpg', 'd');
    await a.repo.saveItem(item('i1', '2026-12-01', '09:00', card: Postcard(media: [photo(keep), photo(drop)])));
    await a.sync(ra);
    expect(server.files.keys, containsAll(['t1/keep.jpg', 't1/drop.jpg']));

    // 사진 하나를 빼고, 새 사진을 막 올린 상태
    a.tick();
    await a.repo.saveItem(item('i1', '2026-12-01', '09:00', card: Postcard(media: [photo(keep)])));
    await a.sync(ra);
    server.files['t1/fresh.jpg'] = Uint8List(1);

    StorageCleaner cleaner() => StorageCleaner(local: a.local, remote: ra, storage: ra, clock: () => now);
    expect(await cleaner().run(), 0, reason: '올린 지 하루가 안 됐으면 둔다');
    now = now.add(const Duration(days: 2));
    ra.created['t1/fresh.jpg'] = now.subtract(const Duration(hours: 1));
    expect(await cleaner().runIfDue(), 1);
    expect(server.files.keys.toSet(), {'t1/keep.jpg', 't1/fresh.jpg'});
    expect(await a.local.isUploaded('t1/drop.jpg'), isFalse, reason: '다시 쓰면 다시 올리도록');
    expect(await cleaner().runIfDue(), 0, reason: '6시간에 한 번만');
  });

  test('친구 여행의 파일은 건드리지 않고, 기기에 못 받은 엽서의 사진도 서버 기록을 보고 남긴다', () async {
    final ra = FakeStorage(server, 'ua', () => now), rb = FakeStorage(server, 'ub', () => now);
    await a.repo.saveTrip(Trip(id: 't1', title: 'Tokyo'));
    await a.sync(ra);
    server.join('t1', 'ub');
    await b.sync(rb);
    final p = await b.writeFile('media/friend.jpg', 'f');
    await b.repo.saveItem(item('i2', '2026-12-02', '10:00', card: Postcard(media: [photo(p)])));
    await b.sync(rb);
    now = now.add(const Duration(days: 3));
    // a는 아직 받지 않았지만 서버 기록에 있으므로 지우지 않는다
    expect(await StorageCleaner(local: a.local, remote: ra, storage: ra, clock: () => now).run(), 0);
    expect(server.files.keys, contains('t1/friend.jpg'));
    // b는 주인이 아니므로 아무것도 지우지 않는다
    server.files['t1/stray.jpg'] = Uint8List(1);
    rb.created['t1/stray.jpg'] = DateTime.utc(2026);
    expect(await StorageCleaner(local: b.local, remote: rb, storage: rb, clock: () => now).run(), 0);
  });

  test('지운 내 여행은 폴더를 통째로 비운다, 안 올린 변경이 있으면 건너뛴다', () async {
    final ra = FakeStorage(server, 'ua', () => now);
    await a.repo.saveTrip(Trip(id: 't1', title: 'Tokyo'));
    final p = await a.writeFile('media/x.jpg', 'x');
    await a.repo.saveItem(item('i1', '2026-12-01', '09:00', card: Postcard(media: [photo(p)])));
    await a.sync(ra);
    a.tick();
    await a.repo.deleteTrip('t1');
    expect(await StorageCleaner(local: a.local, remote: ra, storage: ra, clock: () => now).runIfDue(), 0, reason: '삭제가 아직 안 올라감');
    await a.sync(ra);
    expect(await StorageCleaner(local: a.local, remote: ra, storage: ra, clock: () => now).runIfDue(), 1);
    expect(server.files, isEmpty);
  });

  test('orphans: 쓰지 않고 오래된 것만', () {
    final now = DateTime.utc(2026, 12, 10);
    final files = [
      StoredFile('a.jpg', DateTime.utc(2026, 12, 1)),
      StoredFile('b.jpg', DateTime.utc(2026, 12, 1)),
      StoredFile('c.jpg', DateTime.utc(2026, 12, 9, 12)),
      const StoredFile('d.jpg', null),
    ];
    expect(StorageCleaner.orphans(files, {'a.jpg'}, now), ['b.jpg']);
  });
}
