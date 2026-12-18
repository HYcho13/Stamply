import 'local_sync.dart';
import 'remote.dart';
import 'sync_engine.dart';

/// 저장소에 있는 파일 하나
class StoredFile {
  const StoredFile(this.name, this.createdAt);

  /// 파일 이름(여행 폴더 안, 예: p_123_ab.jpg)
  final String name;
  final DateTime? createdAt;
}

/// 저장소 파일을 보고 지우는 쪽. 앱은 Supabase([SupabaseRemote]), 테스트는 메모리 서버.
abstract class StorageAdmin {
  /// '{tripId}/' 폴더의 파일 목록
  Future<List<StoredFile>> listFiles(String tripId);

  /// 파일을 지운다. [objects]는 '{tripId}/{파일 이름}'
  Future<void> removeFiles(List<String> objects);

  /// 내가 만들었다가 지운 여행 id(서버에는 지웠다는 표시만 남아 있다)
  Future<List<String>> deletedOwnTrips();
}

/// 엽서에서 사진을 빼거나 여행을 지워도 서버 저장소에는 파일이 남는다. 그런 파일을 찾아 지운다.
///
/// * 내가 만든 여행만 정리한다(함께 쓰는 친구 여행은 그 여행 주인이 정리한다).
/// * 무엇을 쓰고 있는지는 기기가 아니라 서버의 기록(지우지 않은 행)으로 판단한다.
///   기기에 아직 못 받은 엽서가 있어도 그 사진을 지우지 않게.
/// * 올린 지 [grace]가 안 된 파일은 두고 본다. 친구가 파일을 올리고 기록은 아직 못 올린 사이일 수 있다.
/// * 기기에 아직 안 올린 변경이 있으면 건너뛴다(다음에 한다).
/// * 너무 자주 돌지 않게 [every]마다 한 번만 한다.
class StorageCleaner {
  StorageCleaner({required this.local, required this.remote, required this.storage, DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  final LocalSync local;
  final SyncRemote remote;
  final StorageAdmin storage;
  final DateTime Function() _now;

  static const grace = Duration(days: 1);
  static const every = Duration(hours: 6);
  static const _metaKey = 'storage_cleaned_at';

  /// 때가 됐으면 정리한다. 지운 파일 수를 돌려준다.
  Future<int> runIfDue() async {
    final last = DateTime.tryParse(await local.meta(_metaKey) ?? '');
    if (last != null && _now().difference(last) < every) return 0;
    if ((await local.pending()).isNotEmpty) return 0;
    final n = await run();
    await local.setMeta(_metaKey, _now().toUtc().toIso8601String());
    return n;
  }

  Future<int> run() async {
    var removed = 0;
    // 1) 지운 내 여행: 폴더를 통째로 비운다
    for (final id in await storage.deletedOwnTrips()) {
      removed += await _remove(id, (await storage.listFiles(id)).map((f) => f.name));
    }
    // 2) 내 여행: 서버 기록 어디에도 없는 파일을 지운다
    final mine = [for (final m in await remote.memberships()) if (m.isOwner) m.tripId];
    for (final id in mine) {
      final used = <String>{};
      for (final table in SyncEngine.tables) {
        for (final row in await remote.pull(table, [id])) {
          if (row['deleted_at'] != null) continue;
          used.addAll(SyncEngine.filesIn(row).map(fileName));
        }
      }
      removed += await _remove(id, orphans(await storage.listFiles(id), used, _now()));
    }
    return removed;
  }

  Future<int> _remove(String tripId, Iterable<String> names) async {
    final objects = [for (final n in names) '$tripId/$n'];
    for (var i = 0; i < objects.length; i += 100) {
      final part = objects.sublist(i, i + 100 > objects.length ? objects.length : i + 100);
      await storage.removeFiles(part);
      // 다시 쓰게 되면 다음 동기화 때 다시 올리도록 '올림' 표시를 지운다
      for (final o in part) {
        await local.unmarkUploaded(o);
      }
    }
    return objects.length;
  }

  static String fileName(String path) => path.substring(path.lastIndexOf('/') + 1);

  /// 서버 기록이 쓰지 않고, 올린 지 [grace]가 지난 파일 이름
  static List<String> orphans(List<StoredFile> stored, Set<String> used, DateTime now) => [
        for (final f in stored)
          if (!used.contains(f.name) && f.createdAt != null && now.difference(f.createdAt!) >= grace) f.name,
      ];
}
