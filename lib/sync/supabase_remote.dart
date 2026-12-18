import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'remote.dart';
import 'storage_cleanup.dart';

/// Supabase 서버. 테이블·권한은 supabase/migrations/ 참고.
class SupabaseRemote implements SyncRemote, StorageAdmin {
  SupabaseRemote(this.client);
  final SupabaseClient client;

  static const bucket = 'media';

  @override
  String get userId => client.auth.currentUser!.id;

  @override
  Future<List<Membership>> memberships() async {
    final rows = await client.from('trip_members').select('trip_id, role, trips(owner_id)').eq('user_id', userId);
    return [
      for (final r in rows)
        Membership(
          tripId: r['trip_id'] as String,
          role: r['role'] as String,
          ownerId: ((r['trips'] as Map?)?['owner_id'] as String?) ?? '',
        ),
    ];
  }

  @override
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict, bool partial = false}) async {
    if (rows.isEmpty) return;
    var send = withoutMissing(table, rows);
    for (var tries = 0;; tries++) {
      try {
        await client.from(table).upsert(send, onConflict: onConflict, defaultToNull: !partial);
        return;
      } on PostgrestException catch (e) {
        // 앱이 서버보다 새 버전이라 서버에 아직 없는 칸(마이그레이션 전)이면 그 칸만 빼고 다시 올린다.
        // 기기에는 그대로 남고, 서버에 칸이 생기면 다음 변경부터 함께 올라간다.
        final col = missingColumn(e);
        if (col == null || tries >= 8) rethrow;
        (_missing[table] ??= {}).add(col);
        send = withoutMissing(table, send);
      }
    }
  }

  /// 서버에 없는 칸(테이블 → 칸 이름). 앱을 다시 켤 때까지 기억한다.
  static final _missing = <String, Set<String>>{};

  static List<Map<String, dynamic>> withoutMissing(String table, List<Map<String, dynamic>> rows) {
    final m = _missing[table];
    if (m == null || m.isEmpty) return rows;
    return [for (final r in rows) Map.of(r)..removeWhere((k, _) => m.contains(k))];
  }

  /// "Could not find the 'city' column of 'trips' in the schema cache"(PGRST204)에서 칸 이름
  static String? missingColumn(PostgrestException e) {
    if (e.code != 'PGRST204' && e.code != '42703') return null;
    final m = RegExp(r"'([^']+)' column|column [^.\s]+\.(\w+)|column \x22?(\w+)\x22? ").firstMatch(e.message);
    return m == null ? null : m.group(1) ?? m.group(2) ?? m.group(3);
  }

  @override
  Future<List<Map<String, dynamic>>> pull(String table, List<String> tripIds, {DateTime? since}) async {
    final out = <Map<String, dynamic>>[];
    const page = 500;
    final idCol = table == 'trips' ? 'id' : 'trip_id';
    // 여행 id가 많으면 URL이 길어지므로 나눠서 묻는다
    for (var i = 0; i < tripIds.length; i += 50) {
      final ids = tripIds.sublist(i, i + 50 > tripIds.length ? tripIds.length : i + 50);
      for (var from = 0;; from += page) {
        var q = client.from(table).select().inFilter(idCol, ids);
        if (since != null) q = q.gt('server_at', since.toUtc().toIso8601String());
        final rows = await q.order('server_at').range(from, from + page - 1);
        out.addAll(rows);
        if (rows.length < page) break;
      }
    }
    return out;
  }

  @override
  Future<void> leaveTrip(String tripId) => client.from('trip_members').delete().eq('trip_id', tripId).eq('user_id', userId);

  @override
  Future<void> upload(String object, Uint8List bytes) => client.storage.from(bucket).uploadBinary(object, bytes, fileOptions: const FileOptions(upsert: true));

  @override
  Future<Uint8List?> download(String object) async {
    try {
      return await client.storage.from(bucket).download(object);
    } on StorageException {
      return null;
    }
  }

  // ── 저장소 정리 ─────────────────────────────────────────

  @override
  Future<List<StoredFile>> listFiles(String tripId) async {
    final out = <StoredFile>[];
    const page = 1000;
    for (var offset = 0;; offset += page) {
      final list = await client.storage.from(bucket).list(path: tripId, searchOptions: SearchOptions(limit: page, offset: offset));
      for (final f in list) {
        if (f.id == null) continue; // 하위 폴더 표시
        out.add(StoredFile(f.name, DateTime.tryParse(f.createdAt ?? '')));
      }
      if (list.length < page) break;
    }
    return out;
  }

  @override
  Future<void> removeFiles(List<String> objects) async {
    if (objects.isNotEmpty) await client.storage.from(bucket).remove(objects);
  }

  @override
  Future<List<String>> deletedOwnTrips() async {
    final rows = await client.from('trips').select('id').eq('owner_id', userId).not('deleted_at', 'is', null);
    return [for (final r in rows) r['id'] as String];
  }

  // ── 함께 쓰기 ─────────────────────────────────────────

  Future<String> createInvite(String tripId, String code) async {
    await client.from('trip_invites').insert({'code': code, 'trip_id': tripId, 'created_by': userId});
    return code;
  }

  Future<String> joinTrip(String code) async => await client.rpc('join_trip', params: {'invite': code}) as String;

  Future<List<Member>> members(String tripId) async {
    final rows = await client.rpc('trip_member_list', params: {'t': tripId}) as List;
    return [for (final r in rows) Member(userId: r['user_id'] as String, role: r['role'] as String, name: r['name'] as String? ?? '')];
  }

  /// 내가 들어간 모든 여행의 멤버(이름 포함), 여행 id별. 홈의 공유 폴더 표시에 쓴다.
  Future<Map<String, List<Member>>> allMembers() async {
    final rows = await client.from('trip_members').select('trip_id, user_id, role, joined_at').order('joined_at');
    final ids = {for (final r in rows) r['user_id'] as String};
    final names = <String, String>{};
    if (ids.isNotEmpty) {
      for (final p in await client.from('profiles').select('id, name').inFilter('id', ids.toList())) {
        names[p['id'] as String] = p['name'] as String? ?? '';
      }
    }
    final out = <String, List<Member>>{};
    for (final r in rows) {
      final u = r['user_id'] as String;
      (out[r['trip_id'] as String] ??= []).add(Member(userId: u, role: r['role'] as String, name: names[u] ?? ''));
    }
    return out;
  }

  Future<void> removeMember(String tripId, String userId) => client.from('trip_members').delete().eq('trip_id', tripId).eq('user_id', userId);

  // ── 프로필·여권 공유 ──────────────────────────────────

  /// 계정에 저장된 이름(없으면 null)
  Future<String?> profileName() async => (await client.from('profiles').select('name').eq('id', userId).maybeSingle())?['name'] as String?;

  Future<void> saveProfile(String name) => client.from('profiles').upsert({'id': userId, 'name': name, 'updated_at': DateTime.now().toUtc().toIso8601String()});

  /// 여권 공유를 켜고 요약을 올린다. 공유 코드를 돌려준다(처음이면 [newCode]를 쓴다).
  Future<String> publishPassport(Map<String, dynamic> snapshot, String Function() newCode) async {
    final old = await client.from('passports').select('share_code').eq('user_id', userId).maybeSingle();
    final code = (old?['share_code'] as String?) ?? newCode();
    await client.from('passports').upsert({
      'user_id': userId,
      'share_code': code,
      'enabled': true,
      'snapshot': snapshot,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    return code;
  }

  Future<void> unpublishPassport() => client.from('passports').update({'enabled': false}).eq('user_id', userId);

  /// 내 여권 공유 상태: 켜져 있으면 코드, 아니면 null
  Future<String?> passportCode() async {
    final r = await client.from('passports').select('share_code, enabled').eq('user_id', userId).maybeSingle();
    return r != null && r['enabled'] == true ? r['share_code'] as String? : null;
  }

  Future<Map<String, dynamic>?> sharedPassport(String code) async {
    final r = await client.rpc('shared_passport', params: {'code': code});
    return r == null ? null : Map<String, dynamic>.from(r as Map);
  }

  /// 탈퇴: 내가 만든 여행의 파일을 저장소에서 지우고, 서버 기록과 계정을 지운다
  Future<void> deleteAccount() async {
    final mine = await client.from('trips').select('id').eq('owner_id', userId);
    for (final t in mine) {
      final id = t['id'] as String;
      while (true) {
        final list = await client.storage.from(bucket).list(path: id, searchOptions: const SearchOptions(limit: 100));
        if (list.isEmpty) break;
        await client.storage.from(bucket).remove([for (final f in list) '$id/${f.name}']);
        if (list.length < 100) break;
      }
    }
    await client.rpc('delete_my_account');
  }
}
