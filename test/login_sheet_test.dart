import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stamply/screens/share/account_sheets.dart';
import 'package:stamply/screens/share/welcome_login.dart';
import 'package:stamply/state/app_settings.dart';
import 'package:stamply/sync/account.dart';
import 'package:stamply/sync/last_login.dart';

import 'helpers.dart';

void main() {
  test('provider 값을 로그인 방법으로 바꾼다', () {
    expect(loginMethodFromProvider('kakao'), LoginMethod.kakao);
    expect(loginMethodFromProvider('Email'), LoginMethod.email);
    expect(loginMethodFromProvider('facebook'), LoginMethod.facebook);
    expect(loginMethodFromProvider('anonymous'), isNull);
    expect(loginMethodFromProvider(''), isNull);
    expect(loginMethodFromProvider(null), isNull);
  });

  test('서버 오류를 한국어 문구로 바꾼다', () {
    expect(authErrorMessage(Exception('AuthApiException(message: Email address "a@example.com" is invalid, statusCode: 400, code: email_address_invalid)')), '쓸 수 없는 이메일 주소예요. 다른 주소를 넣어 주세요');
    expect(authErrorMessage(Exception('AuthApiException(message: Invalid login credentials, statusCode: 400)')), '이메일이나 비밀번호가 맞지 않아요');
    expect(authErrorMessage(Exception('AuthApiException(message: email rate limit exceeded, statusCode: 429, code: over_email_send_rate_limit)')), '잠시 뒤에 다시 시도해 주세요');
  });

  test('서버 설정에서 켜진 소셜 로그인만 고른다', () {
    final on = AccountController.parseEnabledProviders({
      'external': {'email': true, 'kakao': true, 'google': false, 'apple': false, 'facebook': true, 'anonymous_users': true},
      'disable_signup': false,
    });
    expect(on.containsAll({'kakao', 'facebook'}), isTrue);
    expect(on.contains('google'), isFalse);
    expect(on.contains('apple'), isFalse);
    expect(AccountController.parseEnabledProviders(null), isEmpty);
    expect(AccountController.parseEnabledProviders({'external': 'x'}), isEmpty);
    expect(authErrorMessage(const ProviderNotReady('apple')), '이 방법은 아직 준비 중이에요');
  });

  test('마지막 로그인 방법과 이메일을 기억한다', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await LastLogin.load(), isNull);
    await LastLogin.save(LoginMethod.email, email: 'a@b.c');
    var l = await LastLogin.load();
    expect((l!.method, l.email), (LoginMethod.email, 'a@b.c'));
    await LastLogin.save(LoginMethod.kakao, email: 'k@b.c');
    l = await LastLogin.load();
    expect((l!.method, l.email), (LoginMethod.kakao, 'a@b.c'));
  });

  Future<void> open(WidgetTester t, {bool signUp = false}) async {
    final repo = memoryRepo();
    final acc = AccountController(repo: repo);
    await t.pumpWidget(AppScope(
      settings: AppSettings(null),
      child: AccountScope(
        account: acc,
        child: MaterialApp(home: Builder(builder: (ctx) => Scaffold(body: Center(child: TextButton(onPressed: () => showLoginSheet(ctx, signUp: signUp), child: const Text('열기')))))),
      ),
    ));
    await t.tap(find.text('열기'));
    await t.pumpAndSettle();
    addTearDown(() => t.runAsync(() => repo.db.close()));
  }

  testWidgets('마지막으로 쓴 SNS 아래에 말풍선이 뜨고, 회원가입으로 바꾸면 칸이 늘어난다', (t) async {
    SharedPreferences.setMockInitialValues({'last_login_method': 'kakao'});
    await open(t);
    expect(find.text('마지막으로 로그인한\n계정이에요'), findsOneWidget);
    expect(find.bySemanticsLabel('카카오로 계속하기'), findsOneWidget);
    expect(find.text('비밀번호 확인'), findsNothing);
    await t.tap(find.text('회원가입'));
    await t.pumpAndSettle();
    expect(find.text('비밀번호 확인'), findsOneWidget);
    expect(find.text('가입하기'), findsOneWidget);
    expect(find.text('마지막으로 로그인한\n계정이에요'), findsNothing);
  });

  testWidgets('이메일로 로그인했었다면 주소를 채워 두고 로그인 버튼 아래에 말풍선', (t) async {
    SharedPreferences.setMockInitialValues({'last_login_method': 'email', 'last_login_email': 'me@stamply.app'});
    await open(t);
    expect(find.text('me@stamply.app'), findsOneWidget);
    expect(find.text('마지막으로 로그인한\n계정이에요'), findsOneWidget);
  });

  testWidgets('입력 확인 문구', (t) async {
    SharedPreferences.setMockInitialValues({});
    await open(t);
    await t.tap(find.text('로그인').last);
    await t.pump();
    expect(find.text('이메일 주소를 확인해 주세요'), findsOneWidget);
  });

  testWidgets('서버 설정이 없으면 첫 실행 로그인 화면 없이 바로 홈', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = memoryRepo();
    final acc = AccountController(repo: repo);
    await t.pumpWidget(AppScope(
      settings: AppSettings(null),
      child: AccountScope(account: acc, child: MaterialApp(home: FirstLaunchLogin(prefs: prefs, child: const Text('홈')))),
    ));
    expect(find.text('홈'), findsOneWidget);
    expect(find.text('건너뛰기'), findsNothing);
    await t.runAsync(() => repo.db.close());
  });
}
