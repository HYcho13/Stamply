// 실제 Supabase 프로젝트에 붙여 로그인·동기화·초대·여권 공유를 끝까지 돌려 보는 점검.
// 평소 `flutter test`에서는 건너뛴다. 돌리려면(PowerShell):
//   $env:STAMPLY_LIVE=1; flutter test test/live/supabase_live_test.dart
// config/keys.json의 SUPABASE_URL·SUPABASE_PUBLISHABLE_KEY를 쓰고, 테스트용 익명 계정 둘을 만들었다가 끝나면 탈퇴시켜 지운다.
// (Supabase Authentication → Sign In / Providers에서 Anonymous sign-ins를 켜야 한다)
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/database.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/media_files.dart';
import 'package:stamply/sync/account.dart' show Backend, newShareCode;
import 'package:stamply/sync/local_sync.dart';
import 'package:stamply/sync/supabase_remote.dart';
import 'package:stamply/sync/sync_engine.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient, AuthClientOptions, AuthFlowType, PostgrestException;

class _Device {
  _Device(this.name) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    dir = Directory.systemTemp.createTempSync('stamply_live_$name');
    files = MediaFiles(dir.path);
    repo = TripRepository(AppDatabase(NativeDatabase.memory()));
    local = LocalSync(repo.db);
  }
  final String name;
  late final Directory dir;
  late final MediaFiles files;
  late final TripRepository repo;
  late final LocalSync local;
  int _n = 0;
  Future<SyncReport> sync(SupabaseRemote r) => SyncEngine(local: local, remote: r, files: files, newId: (p) => newId('$p$name${_n++}')).run();
}

void main() {
  final live = Platform.environment['STAMPLY_LIVE'] == '1';
  final keysFile = File('config/keys.json');
  final keys = keysFile.existsSync() ? jsonDecode(keysFile.readAsStringSync()) as Map<String, dynamic> : const <String, dynamic>{};
  final url = Backend.normalizeUrl(keys['SUPABASE_URL'] as String? ?? '');
  final key = (keys['SUPABASE_PUBLISHABLE_KEY'] ?? keys['SUPABASE_ANON_KEY']) as String? ?? '';

  SupabaseClient client() => SupabaseClient(url, key, authOptions: const AuthClientOptions(autoRefreshToken: false, authFlowType: AuthFlowType.implicit));

  test('실제 서버: 로그인 → 올리기 → 초대·참여 → 친구가 고친 것 받기 → 여권 공유 → 탈퇴', () async {
    // 서버 설정 보기
    final http = HttpClient();
    final req = await http.getUrl(Uri.parse('$url/auth/v1/settings'));
    req.headers.set('apikey', key);
    final res = await req.close();
    final settings = jsonDecode(await res.transform(utf8.decoder).join()) as Map<String, dynamic>;
    final ext = (settings['external'] as Map).entries.where((e) => e.value == true).map((e) => e.key).toList();
    // ignore: avoid_print
    print('[설정] 켜진 로그인: $ext, 이메일 자동확인: ${settings['mailer_autoconfirm']}');

    final c1 = client(), c2 = client(), guest = client();
    final a = _Device('a'), b = _Device('b');
    SupabaseRemote? r1, r2;
    final log = <String>[];
    void step(String s) {
      log.add(s);
      // ignore: avoid_print
      print('[통과] $s');
    }

    try {
      // 익명 로그인이 꺼져 있으면, 이메일 확인이 꺼진 경우에 한해 임시 이메일 계정으로 대신한다
      Future<void> signIn(SupabaseClient c, String tag) async {
        try {
          await c.auth.signInAnonymously();
        } catch (_) {
          final email = 'stamply.live.${DateTime.now().millisecondsSinceEpoch}.$tag@example.com';
          final res = await c.auth.signUp(email: email, password: 'Live-${newShareCode()}-${newShareCode()}');
          if (res.session == null) throw StateError('익명 로그인도, 확인 없는 이메일 가입도 꺼져 있어요');
        }
      }

      await signIn(c1, 'a');
      await signIn(c2, 'b');
      r1 = SupabaseRemote(c1);
      r2 = SupabaseRemote(c2);
      step('테스트 계정 2개 로그인');

      // 1) 로그인 전에 쓴 기록을 첫 동기화로 올린다
      final tripId = newId('tlive');
      await a.repo.saveTrip(Trip(id: tripId, title: 'Live Test', country: 'JP'));
      final photo = File(a.files.resolve('media/live_${DateTime.now().microsecondsSinceEpoch}.jpg'));
      await photo.parent.create(recursive: true);
      await photo.writeAsBytes(List.generate(2048, (i) => i % 256));
      final rel = a.files.toRelative(photo.path)!;
      await a.repo.saveItem(TripItem(
          id: newId('ilive'),
          tripId: tripId,
          day: '2026-12-24',
          time: '18:00',
          text: '첫 일정',
          card: Postcard(memo: '엽서 메모', media: [MediaItem(path: rel, kind: MediaKind.image, aspect: 1)])));
      final up = await a.sync(r1);
      expect(up.pushed, greaterThanOrEqualTo(3));
      expect(await a.local.pending(), isEmpty);
      final serverTrip = await c1.from('trips').select().eq('id', tripId).single();
      expect(serverTrip['owner_id'], c1.auth.currentUser!.id);
      step('여행·일정·엽서 올리기 (${up.pushed}건) + 사진 파일');

      // 1-2) 로그인 연동 뒤 서버에 보관된다: 같은 계정의 새 기기(앱을 지웠다 다시 깐 경우)에서 그대로 받는다
      final a2 = _Device('a2');
      try {
        final got = await a2.sync(r1);
        expect(got.changedTrips, contains(tripId));
        expect((await a2.repo.trips()).singleWhere((t) => t.id == tripId).title, 'Live Test');
        final kept = await a2.repo.items(tripId);
        expect(kept.single.text, '첫 일정');
        expect(kept.single.card!.memo, '엽서 메모');
        expect(File(a2.files.resolve(rel)).lengthSync(), 2048);
      } finally {
        await a2.repo.db.close();
      }
      step('로그인 연동 뒤 서버에 보관 → 같은 계정 새 기기에서 여행·엽서·사진 그대로 받음');

      // 2) 초대하지 않은 친구는 못 본다
      expect(await c2.from('trips').select().eq('id', tripId), isEmpty);
      expect(await r2.download('$tripId/${rel.split('/').last}'), isNull);
      step('초대 전 친구는 여행·사진을 볼 수 없음(RLS)');

      // 3) 초대 코드로 참여하고 받기
      final code = await r1.createInvite(tripId, newShareCode());
      expect(await r2.joinTrip(code.toLowerCase()), tripId);
      final down = await b.sync(r2);
      expect(down.changedTrips, contains(tripId));
      final items = await b.repo.items(tripId);
      expect(items.single.card!.memo, '엽서 메모');
      expect(File(b.files.resolve(rel)).lengthSync(), 2048);
      step('초대 코드로 참여 → 여행·엽서·사진 내려받기');

      // 4) 친구가 고치고 더한 것이 만든 사람에게 온다
      final it = items.single..text = '친구가 고친 일정';
      await b.repo.saveItem(it);
      await b.repo.saveItem(TripItem(id: newId('ilive'), tripId: tripId, day: '2026-12-25', text: '친구가 넣은 일정'));
      await b.sync(r2);
      await a.sync(r1);
      expect((await a.repo.items(tripId)).map((e) => e.text).toSet(), {'친구가 고친 일정', '친구가 넣은 일정'});
      final members = await r1.members(tripId);
      expect(members.length, 2);
      expect((await r2.allMembers())[tripId]!.length, 2, reason: '홈 공유 폴더 표시용 멤버 목록');
      step('친구가 고친 내용이 만든 사람 기기에 반영, 멤버 2명');

      // 5) 친구가 지우면 나가기만 한다
      await b.repo.deleteTrip(tripId);
      await b.sync(r2);
      expect((await r1.members(tripId)).length, 1);
      await a.sync(r1);
      expect((await a.repo.trips()).map((t) => t.id), contains(tripId));
      step('친구가 여행을 지우면 나가기만 하고 원본은 남음');

      // 5-2) 보안: 내보낸 친구는 바로 못 보고, 예전 초대 코드로 다시 못 들어온다. 틀린 코드는 알아듣는 오류.
      final code2 = await r1.createInvite(tripId, newShareCode());
      expect(await r2.joinTrip(code2), tripId);
      expect(await c2.from('trips').select('id').eq('id', tripId), isNotEmpty);
      await r1.removeMember(tripId, c2.auth.currentUser!.id);
      expect(await c2.from('trips').select('id').eq('id', tripId), isEmpty);
      expect(await c2.from('trip_items').select('id').eq('trip_id', tripId), isEmpty);
      expect(await r2.download('$tripId/${rel.split('/').last}'), isNull);
      await expectLater(r2.joinTrip(code2), throwsA(predicate((e) => e is PostgrestException && e.message.contains('초대 코드'))));
      await expectLater(guest.from('trips').select('id').limit(1), throwsA(isA<PostgrestException>()));
      step('내보낸 친구 접근 차단 + 예전 초대 코드 무효 + 비로그인 테이블 접근 차단');

      // 6) 여권 공유: 로그인하지 않은 사람도 코드로 본다
      final pcode = await r1.publishPassport({
        'v': 1,
        'name': 'LIVE',
        'cover': 'navy',
        'trips': [
          {'title': 'Live Test', 'country': 'JP', 'visited': {'JP': '2026-12-24'}}
        ],
      }, newShareCode);
      final seen = await SupabaseRemote(guest).sharedPassport(pcode);
      expect(seen?['name'], 'LIVE');
      await r1.unpublishPassport();
      expect(await SupabaseRemote(guest).sharedPassport(pcode), isNull);
      step('여권 공유 켜기 → 비로그인으로 보기 → 끄면 안 보임');
    } finally {
      // 8) 정리: 두 계정 탈퇴(서버 기록·사진 삭제)
      var cleaned = 0;
      for (final r in [r2, r1]) {
        if (r == null) continue;
        try {
          await r.deleteAccount();
          cleaned++;
        } catch (e) {
          // ignore: avoid_print
          print('[정리 실패] $e');
        }
      }
      // ignore: avoid_print
      print('[정리] 테스트 계정 $cleaned개 탈퇴');
      await a.repo.db.close();
      await b.repo.db.close();
      http.close();
    }
    expect(log.length, 9);
  }, skip: !live || url.isEmpty ? 'STAMPLY_LIVE=1 이고 config/keys.json에 SUPABASE_URL이 있을 때만 돈다' : false, timeout: const Timeout(Duration(minutes: 3)));
}
