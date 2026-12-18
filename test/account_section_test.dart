import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/screens/share/account_section.dart';
import 'package:stamply/screens/share/shared_folder.dart';
import 'package:stamply/state/app_settings.dart';
import 'package:stamply/sync/account.dart';
import 'package:stamply/sync/remote.dart';

import 'helpers.dart';

void main() {
  testWidgets('서버 설정이 없으면 로그인은 준비 중이고, 기기에만 저장된다고 알린다', (t) async {
    final repo = memoryRepo();
    final acc = AccountController(repo: repo);
    await t.pumpWidget(AppScope(
      settings: AppSettings(null),
      child: AccountScope(account: acc, child: MaterialApp(home: Scaffold(body: ListView(children: const [AccountSection()])))),
    ));
    expect(find.text('계정과 공유'), findsOneWidget);
    expect(find.text('준비 중'), findsOneWidget);
    expect(find.text('친구 여권 보기'), findsNothing);
    expect(find.text('이 기기에만 저장돼요'), findsOneWidget);
    await t.runAsync(() => repo.db.close());
  });

  testWidgets('공유 폴더 표시: 두 명 이상일 때만 "함께 N명"', (t) async {
    final repo = memoryRepo();
    final acc = AccountController(repo: repo)
      ..tripMembers = {
        't1': const [Member(userId: 'u1', role: 'owner', name: '지민'), Member(userId: 'u2', role: 'editor', name: '친구')],
        't2': const [Member(userId: 'u1', role: 'owner', name: '지민')],
      };
    Widget app(String id) => AppScope(
          settings: AppSettings(null),
          child: AccountScope(account: acc, child: MaterialApp(home: Scaffold(body: Center(child: SharedBadge(tripId: id))))),
        );
    expect(acc.isShared('t1'), isTrue);
    expect(acc.isShared('t2'), isFalse);
    await t.pumpWidget(app('t1'));
    expect(find.text('함께 2명'), findsOneWidget);
    await t.pumpWidget(app('t2'));
    expect(find.textContaining('함께'), findsNothing);
    await t.runAsync(() => repo.db.close());
  });

  test('초대·여권 링크와 코드 정리', () {
    final j = IncomingLink.parse(Uri.parse('stamply://join/abc-234'))!;
    expect((j.kind, j.code), ('join', 'ABC234'));
    expect(IncomingLink.parse(Uri.parse('stamply://passport/PPP234'))!.kind, 'passport');
    expect(IncomingLink.parse(Uri.parse('stamply://login-callback?code=x')), isNull);
    expect(IncomingLink.parse(Uri.parse('https://example.com/join/ABC234')), isNull);
    expect(Backend.normalizeUrl('https://abc.supabase.co/rest/v1/'), 'https://abc.supabase.co');
    expect(Backend.normalizeUrl('https://abc.supabase.co/'), 'https://abc.supabase.co');
    final code = newShareCode();
    expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
  });
}
