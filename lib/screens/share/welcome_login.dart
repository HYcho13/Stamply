import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../sync/account.dart';
import '../../widgets/glass.dart';
import 'account_sheets.dart';

/// 앱을 처음 열었을 때 로그인·회원가입 화면을 먼저 보여준다.
/// 건너뛰거나 로그인하면 기억해 두고, 다음부터는 바로 [child](홈)로 들어간다.
/// 서버 설정이 없거나 이미 로그인돼 있으면 보여주지 않는다.
class FirstLaunchLogin extends StatefulWidget {
  const FirstLaunchLogin({super.key, required this.prefs, required this.child});
  final SharedPreferences? prefs;
  final Widget child;

  static const seenKey = 'welcome_login_seen';

  @override
  State<FirstLaunchLogin> createState() => _FirstLaunchLoginState();
}

class _FirstLaunchLoginState extends State<FirstLaunchLogin> {
  late bool _seen = widget.prefs?.getBool(FirstLaunchLogin.seenKey) ?? false;

  void _done() {
    if (_seen) return;
    widget.prefs?.setBool(FirstLaunchLogin.seenKey, true);
    setState(() => _seen = true);
  }

  @override
  Widget build(BuildContext context) {
    final acc = AccountScope.of(context);
    final show = !_seen && acc.configured && !acc.signedIn;
    // 소셜 로그인은 브라우저를 다녀온 뒤 로그인되므로, 로그인된 걸 보면 넘어간다
    if (!_seen && acc.signedIn) WidgetsBinding.instance.addPostFrameCallback((_) => _done());
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: .98, end: 1.0).animate(a), child: child),
      ),
      child: show ? _WelcomeLogin(key: const ValueKey('welcome'), onDone: _done) : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

class _WelcomeLogin extends StatelessWidget {
  const _WelcomeLogin({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onDone,
              style: TextButton.styleFrom(foregroundColor: c.ink2, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10)),
              child: Text(tr('건너뛰기', 'Skip'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Stamply', textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -.8, color: c.ink)),
                    const SizedBox(height: 6),
                    Text(tr('여행마다 엽서 한 장씩, 다이어리로 남겨요', 'A postcard for every plan, kept as a travel diary'), textAlign: TextAlign.center, style: TextStyle(fontSize: 14.5, color: c.ink2)),
                    const SizedBox(height: 28),
                    Glass(
                      radius: 28,
                      opacity: c.dark ? .55 : .7,
                      tint: c.glassTint,
                      padding: const EdgeInsets.all(16),
                      child: LoginForm(onDone: onDone, doneOnSocial: false),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
