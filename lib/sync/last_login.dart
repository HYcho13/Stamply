import 'package:shared_preferences/shared_preferences.dart';

/// 로그인 방법. 로그인 화면에서 '마지막으로 로그인한 계정이에요' 말풍선을 어디에 띄울지 정한다.
enum LoginMethod { email, kakao, naver, facebook, google, apple }

/// Supabase 사용자 정보의 provider 값('email', 'kakao' …)을 로그인 방법으로 바꾼다.
/// 익명 로그인이나 모르는 값이면 null.
LoginMethod? loginMethodFromProvider(String? provider) {
  final p = provider?.trim().toLowerCase();
  if (p == null || p.isEmpty) return null;
  for (final m in LoginMethod.values) {
    if (m.name == p) return m;
  }
  return null;
}

/// 마지막으로 로그인한 방법과 이메일을 기기에 기억한다(로그아웃해도 남는다).
class LastLogin {
  const LastLogin(this.method, {this.email});
  final LoginMethod method;
  final String? email;

  static const _kMethod = 'last_login_method', _kEmail = 'last_login_email';

  static Future<LastLogin?> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final m = loginMethodFromProvider(p.getString(_kMethod));
      if (m == null) return null;
      return LastLogin(m, email: p.getString(_kEmail));
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(LoginMethod m, {String? email}) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kMethod, m.name);
      if (m == LoginMethod.email && email != null && email.isNotEmpty) await p.setString(_kEmail, email);
    } catch (_) {
      // 테스트 등 플러그인이 없는 환경
    }
  }
}
