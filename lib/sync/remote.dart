import 'dart:typed_data';

/// 내가 들어가 있는 서버 여행 하나
class Membership {
  const Membership({required this.tripId, required this.ownerId, required this.role});
  final String tripId;
  final String ownerId;

  /// owner 또는 editor
  final String role;
  bool get isOwner => role == 'owner';
}

/// 여행을 함께 쓰는 사람
class Member {
  const Member({required this.userId, required this.role, required this.name});
  final String userId, role, name;
  bool get isOwner => role == 'owner';
}

/// 서버 쪽. 앱은 Supabase([SupabaseRemote])를 쓰고, 테스트는 메모리 서버를 쓴다.
///
/// 행은 서버 칸 이름(snake_case) 그대로의 Map이다. 시각은 ISO 8601 문자열.
abstract class SyncRemote {
  /// 로그인한 계정 id
  String get userId;

  Future<List<Membership>> memberships();

  /// 행을 올린다. 같은 키가 있으면 고치되, 서버의 updated_at이 더 새것이면 서버가 무시한다.
  /// 지운 기록(deleted_at만 있는 행)은 [partial]로 보내서 빈 칸이 기본값으로 채워지게 한다.
  Future<void> upsert(String table, List<Map<String, dynamic>> rows, {required String onConflict, bool partial = false});

  /// [tripIds] 여행의 행 중 서버가 [since] 뒤에 받은 것(server_at 기준). [since]가 null이면 전부.
  Future<List<Map<String, dynamic>>> pull(String table, List<String> tripIds, {DateTime? since});

  /// 함께 쓰던 여행에서 나간다
  Future<void> leaveTrip(String tripId);

  /// 저장소에 파일을 올린다(같은 경로면 덮어씀). [object]는 '{tripId}/{파일 이름}'.
  Future<void> upload(String object, Uint8List bytes);

  /// 없으면 null
  Future<Uint8List?> download(String object);
}
