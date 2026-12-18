import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show OAuthProvider;

import '../../widgets/passport_cover_art.dart';
import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../sync/account.dart';
import '../../sync/last_login.dart';
import 'share_ui.dart';

/// 로그인·회원가입 시트. 위 오른쪽 글자로 두 모드를 오가고(칸이 제자리에서 늘고 줄어든다),
/// 아래에 SNS 간편 로그인 원형 뱃지(카카오·네이버·페이스북·Google·Apple)를 둔다.
/// 마지막으로 로그인한 방법 아래에는 '마지막으로 로그인한 계정이에요' 말풍선이 뜬다.
/// 로그인·가입 서버 오류를 짧은 해요체 문구로 바꾼다
String authErrorMessage(Object e) {
  final s = e.toString();
  if (s.contains('already registered') || s.contains('user_already_exists')) return tr('이미 가입된 이메일이에요. 로그인해 주세요', 'This email is already registered. Please sign in');
  if (s.contains('Invalid login credentials')) return tr('이메일이나 비밀번호가 맞지 않아요', 'Wrong email or password');
  if (s.contains('Email not confirmed')) return tr('메일함에서 인증을 먼저 마쳐 주세요', 'Please confirm your email first');
  if (s.contains('email_address_invalid') || RegExp(r'Email address .* is invalid').hasMatch(s)) return tr('쓸 수 없는 이메일 주소예요. 다른 주소를 넣어 주세요', 'This email can’t be used. Try another one');
  if (s.contains('weak_password') || s.contains('Password should')) return tr('비밀번호를 조금 더 길게 만들어 주세요', 'Please use a longer password');
  if (s.contains('rate limit') || s.contains('over_email_send_rate_limit')) return tr('잠시 뒤에 다시 시도해 주세요', 'Please try again in a moment');
  if (s.contains('Signups not allowed') || s.contains('signup_disabled')) return tr('지금은 가입을 받지 않고 있어요', 'Sign-ups are closed right now');
  if (s.contains('Unsupported provider') || s.contains('provider is not enabled')) return tr('이 방법은 아직 준비 중이에요', 'This option isn’t ready yet');
  return friendlyError(e);
}

Future<void> showLoginSheet(BuildContext context, {bool signUp = false}) =>
    showGlassSheet<void>(context, (ctx) => LoginForm(signUp: signUp, onDone: () => Navigator.pop(ctx)));

/// 로그인·회원가입 입력과 SNS 버튼. 시트와 첫 실행 화면이 함께 쓴다.
/// 로그인에 성공하거나(소셜은 브라우저를 연 뒤) [onDone]을 부른다.
class LoginForm extends StatefulWidget {
  const LoginForm({super.key, this.signUp = false, this.onDone, this.doneOnSocial = true});
  final bool signUp;
  final VoidCallback? onDone;

  /// 소셜 로그인 창을 연 뒤 바로 [onDone]을 부를지. 첫 실행 화면은 실제 로그인될 때까지 기다린다.
  final bool doneOnSocial;
  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late bool _signUp = widget.signUp;
  bool _busy = false;
  String? _err, _info;
  LastLogin? _last;

  @override
  void initState() {
    super.initState();
    LastLogin.load().then((l) {
      if (!mounted || l == null) return;
      setState(() => _last = l);
      if (l.method == LoginMethod.email && _email.text.isEmpty && l.email != null) _email.text = l.email!;
    });
  }

  @override
  void dispose() {
    for (final t in [_name, _email, _password, _confirm]) {
      t.dispose();
    }
    super.dispose();
  }

  /// f가 true를 돌려주면 시트를 닫는다.
  Future<void> _run(Future<bool> Function() f) async {
    setState(() {
      _busy = true;
      _err = null;
      _info = null;
    });
    try {
      final close = await f();
      if (close && mounted) widget.onDone?.call();
    } catch (e) {
      if (mounted) setState(() => _err = authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _switch() => setState(() {
        _signUp = !_signUp;
        _err = null;
        _info = null;
      });

  void _submit(AccountController acc) {
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    final pw = _password.text;
    if (_signUp && _name.text.trim().isEmpty) return setState(() => _err = tr('이름을 적어 주세요', 'Please enter your name'));
    if (!email.contains('@')) return setState(() => _err = tr('이메일 주소를 확인해 주세요', 'Please check your email address'));
    if (pw.isEmpty) return setState(() => _err = tr('비밀번호를 적어 주세요', 'Please enter your password'));
    if (_signUp && !strongEnoughPassword(pw)) return setState(() => _err = tr('비밀번호는 영문과 숫자를 섞어 8자 이상이에요', 'Use at least 8 characters with letters and numbers'));
    if (_signUp && _confirm.text != pw) return setState(() => _err = tr('비밀번호가 서로 달라요', 'Passwords don’t match'));
    if (_signUp) {
      _run(() async {
        final signedIn = await acc.signUpWithPassword(email, pw, name: _name.text);
        if (!signedIn && mounted) {
          setState(() {
            _signUp = false;
            _info = tr('인증 메일을 보냈어요. 메일의 링크를 누른 뒤 로그인해 주세요', 'We sent a confirmation email. Tap the link, then sign in');
          });
        }
        return signedIn;
      });
    } else {
      _run(() async {
        await acc.signInWithPassword(email, pw);
        return true;
      });
    }
  }

  void _social(AccountController acc, OAuthProvider p) => _run(() async {
        await acc.signInWith(p);
        return widget.doneOnSocial;
      });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final acc = AccountScope.read(context);
    Widget field(String label, TextEditingController ctl, String hint, {bool obscure = false, TextInputType? type, Iterable<String>? hints, bool last = false, List<TextInputFormatter>? formatters}) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 6),
              child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.ink2)),
            ),
            TextField(
              controller: ctl,
              obscureText: obscure,
              keyboardType: type,
              autofillHints: hints,
              inputFormatters: formatters,
              textInputAction: last ? TextInputAction.done : TextInputAction.next,
              onSubmitted: last ? (_) => _submit(acc) : null,
              style: TextStyle(color: c.ink, fontSize: 16),
              decoration: sheetField(context, hint),
            ),
          ]),
        );
    final lastEmail = !_signUp && _last?.method == LoginMethod.email;
    final sns = <_Sns>[
      _Sns(LoginMethod.kakao, tr('카카오로 계속하기', 'Continue with Kakao'), const Color(0xFFFEE500), const CustomPaint(size: Size(24, 22), painter: _KakaoSymbol()), () => _social(acc, OAuthProvider.kakao)),
      // Supabase에 네이버 공급자가 없어서 아직 연결하지 않았다
      _Sns(LoginMethod.naver, tr('네이버로 계속하기', 'Continue with Naver'), const Color(0xFF03C75A), const Text('N', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Colors.white, height: 1)),
          () => setState(() => _err = tr('네이버 로그인은 준비 중이에요', 'Naver sign-in is coming soon'))),
      _Sns(LoginMethod.facebook, tr('페이스북으로 계속하기', 'Continue with Facebook'), const Color(0xFF1877F2), const Icon(Icons.facebook, size: 30, color: Colors.white), () => _social(acc, OAuthProvider.facebook)),
      _Sns(LoginMethod.google, tr('Google로 계속하기', 'Continue with Google'), Colors.white, const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF4285F4), height: 1)),
          () => _social(acc, OAuthProvider.google),
          border: true),
      _Sns(LoginMethod.apple, tr('Apple로 계속하기', 'Continue with Apple'), c.dark ? Colors.white : Colors.black, Icon(Icons.apple, size: 24, color: c.dark ? Colors.black : Colors.white), () => _social(acc, OAuthProvider.apple)),
    ];
    return AutofillGroup(
      child: AnimatedSize(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // 제목 + 오른쪽 위 모드 바꾸기
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 16, top: 2),
            child: Row(children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  layoutBuilder: (cur, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, if (cur != null) cur]),
                  child: Text(_signUp ? tr('회원가입', 'Sign up') : tr('로그인', 'Sign in'), key: ValueKey(_signUp), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.ink)),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _busy ? null : _switch,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Text(_signUp ? tr('로그인', 'Sign in') : tr('회원가입', 'Sign up'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: c.ink2)),
                ),
              ),
            ]),
          ),
          if (_signUp) field(tr('이름', 'Name'), _name, tr('여권에 보일 이름', 'Name on your passport'), hints: const [AutofillHints.name], formatters: const [PassportNameFormatter()]),
          field(tr('이메일', 'Email'), _email, tr('이메일 주소 입력', 'Email address'), type: TextInputType.emailAddress, hints: const [AutofillHints.email]),
          field(tr('비밀번호', 'Password'), _password, _signUp ? tr('영문+숫자 8자 이상', '8+ letters and numbers') : tr('비밀번호 입력', 'Password'), obscure: true, hints: [_signUp ? AutofillHints.newPassword : AutofillHints.password], last: !_signUp),
          if (_signUp) field(tr('비밀번호 확인', 'Confirm password'), _confirm, tr('한 번 더 입력', 'Type it again'), obscure: true, hints: const [AutofillHints.newPassword], last: true),
          if (_err != null) Padding(padding: const EdgeInsets.only(bottom: 10, left: 4), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
          if (_info != null) Padding(padding: const EdgeInsets.only(bottom: 10, left: 4), child: Text(_info!, style: TextStyle(color: c.ink2, fontSize: 13.5))),
          const SizedBox(height: 4),
          SheetButton(label: _signUp ? tr('가입하기', 'Sign up') : tr('로그인', 'Sign in'), primary: true, busy: _busy, onTap: () => _submit(acc)),
          if (lastEmail) const _LastBubble(anchor: .5),
          SizedBox(height: lastEmail ? 14 : 24),
          Center(child: Text(_signUp ? tr('간편하게 SNS로 가입', 'Or sign up with') : tr('간편하게 SNS 로그인', 'Or sign in with'), style: TextStyle(fontSize: 12.5, color: c.ink3))),
          const SizedBox(height: 12),
          _SnsRow(items: sns, last: _signUp ? null : _last?.method, busy: _busy),
          const SizedBox(height: 16),
          Text(tr('로그인하지 않아도 모든 기능을 쓸 수 있어요', 'Everything works without signing in'), textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: c.ink3)),
        ]),
      ),
    );
  }
}

class _Sns {
  const _Sns(this.method, this.label, this.color, this.logo, this.onTap, {this.border = false});
  final LoginMethod method;
  final String label;
  final Color color;
  final Widget logo;
  final VoidCallback onTap;
  final bool border;
}

/// SNS 뱃지 한 줄. 마지막으로 로그인한 방법이 있으면 그 뱃지 아래에 말풍선을 단다.
class _SnsRow extends StatelessWidget {
  const _SnsRow({required this.items, required this.last, required this.busy});
  final List<_Sns> items;
  final LoginMethod? last;
  final bool busy;
  static const _size = 46.0, _gap = 14.0;
  @override
  Widget build(BuildContext context) {
    final rowW = items.length * _size + (items.length - 1) * _gap;
    final i = last == null ? -1 : items.indexWhere((s) => s.method == last);
    return LayoutBuilder(builder: (context, box) {
      final left = (box.maxWidth - rowW) / 2;
      final anchor = i < 0 ? null : (left + i * (_size + _gap) + _size / 2) / box.maxWidth;
      return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 0; k < items.length; k++) ...[
            if (k > 0) const SizedBox(width: _gap),
            _SnsBadge(item: items[k], size: _size, onTap: busy ? null : items[k].onTap),
          ],
        ]),
        if (anchor != null) _LastBubble(anchor: anchor),
      ]);
    });
  }
}

/// SNS 간편 로그인 원형 뱃지(색 원 + 로고)
class _SnsBadge extends StatelessWidget {
  const _SnsBadge({required this.item, required this.size, required this.onTap});
  final _Sns item;
  final double size;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: onTap == null ? .45 : 1,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.color,
                shape: BoxShape.circle,
                border: item.border ? Border.all(color: Colors.black.withValues(alpha: .1)) : null,
              ),
              child: item.logo,
            ),
          ),
        ),
      );
}

/// '마지막으로 로그인한 계정이에요' 유리 말풍선. [anchor]는 꼬리가 가리킬 가로 위치(0~1).
/// 말풍선 몸통은 시트 밖으로 나가지 않게 양끝에서 멈추고, 꼬리만 뱃지를 따라간다.
class _LastBubble extends StatelessWidget {
  const _LastBubble({required this.anchor});
  final double anchor;
  static const _w = 150.0, _tail = 7.0;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final bg = c.dark ? const Color(0xFF3A3A3E) : Colors.white;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, (1 - t) * -6), child: child)),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final cx = anchor * w;
        final left = (cx - _w / 2).clamp(0.0, (w - _w).clamp(0.0, double.infinity));
        return SizedBox(
          height: 52,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              left: left,
              top: _tail + 2,
              width: _w,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: c.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 12, offset: const Offset(0, 3))],
                ),
                child: Text(tr('마지막으로 로그인한\n계정이에요', 'Last used\naccount'), textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, height: 1.3, fontWeight: FontWeight.w500, color: c.ink2)),
              ),
            ),
            Positioned(
              left: cx - _tail,
              top: 3,
              child: CustomPaint(size: const Size(_tail * 2, _tail), painter: _Tail(bg)),
            ),
          ]),
        );
      }),
    );
  }
}

class _Tail extends CustomPainter {
  const _Tail(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()
      ..moveTo(0, s.height)
      ..lineTo(s.width / 2, 0)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Tail old) => old.color != color;
}

/// 처음 로그인했는데 기기와 계정 모두에 여행이 있을 때: 내려받기 또는 합치기
Future<void> showLinkChoiceSheet(BuildContext context) => showGlassSheet<void>(context, (_) => const _LinkChoice());

class _LinkChoice extends StatefulWidget {
  const _LinkChoice();
  @override
  State<_LinkChoice> createState() => _LinkChoiceState();
}

class _LinkChoiceState extends State<_LinkChoice> {
  LinkChoice? _busy;

  Future<void> _go(LinkChoice c) async {
    setState(() => _busy = c);
    final acc = AccountScope.read(context);
    final nav = Navigator.of(context);
    await acc.choose(c);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopScope(
      canPop: false,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SheetHead(tr('기기와 계정 데이터 맞추기', 'Sync device and account'), body: tr('이 계정에 저장된 여행이 있고, 이 기기에도 로그인 전에 쓴 여행이 있어요. 어떻게 할까요?', 'This account has saved trips, and this device has trips from before you signed in. What should we do?')),
        SheetButton(label: tr('지금 기기 데이터를 계정에 합치기', 'Merge this device into the account'), primary: true, busy: _busy == LinkChoice.merge, onTap: _busy == null ? () => _go(LinkChoice.merge) : null),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
          child: Text(tr('양쪽 여행이 모두 남고, 이어서 함께 맞춰져요.', 'Trips from both stay and keep syncing.'), style: TextStyle(fontSize: 12.5, color: c.ink2)),
        ),
        SheetButton(label: tr('계정 데이터 내려받기', 'Download account data'), busy: _busy == LinkChoice.download, onTap: _busy == null ? () => _go(LinkChoice.download) : null),
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
          child: Text(tr('계정의 여행만 남아요. 로그인 전에 이 기기에서 쓴 여행은 지워져요.', 'Only the account’s trips stay. Trips made on this device before signing in are removed.'), style: TextStyle(fontSize: 12.5, color: c.ink2)),
        ),
      ]),
    );
  }
}

/// 로그아웃·탈퇴 확인: 기기 데이터를 남길지 고른다. 고르지 않고 닫으면 아무것도 하지 않는다.
Future<void> showSignOutSheet(BuildContext context, {bool deleteAccount = false}) => showGlassSheet<void>(context, (_) => _SignOut(deleteAccount: deleteAccount));

class _SignOut extends StatefulWidget {
  const _SignOut({required this.deleteAccount});
  final bool deleteAccount;
  @override
  State<_SignOut> createState() => _SignOutState();
}

class _SignOutState extends State<_SignOut> {
  bool? _busy;
  String? _err;

  Future<void> _go(bool keep) async {
    setState(() {
      _busy = keep;
      _err = null;
    });
    final acc = AccountScope.read(context);
    final nav = Navigator.of(context);
    try {
      if (widget.deleteAccount) {
        await acc.deleteAccount(keepLocal: keep);
      } else {
        await acc.signOut(keepLocal: keep);
      }
      if (mounted) nav.pop();
    } catch (e) {
      if (mounted) setState(() => _err = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final del = widget.deleteAccount;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(
        del ? tr('탈퇴', 'Delete account') : tr('로그아웃', 'Sign out'),
        body: del ? tr('서버에 저장된 여행과 사진, 내가 만든 함께 쓰는 여행이 모두 지워지고 되돌릴 수 없어요. 이 기기의 기록은 어떻게 할까요?', 'Your trips and photos on the server, and shared trips you made, will be deleted for good. What about the data on this device?') : tr('이 기기에 있는 계정 여행은 어떻게 할까요?', 'What should happen to the account’s trips on this device?'),
      ),
      SheetButton(label: tr('이 기기에 남기기', 'Keep on this device'), primary: !del, busy: _busy == true, onTap: _busy == null ? () => _go(true) : null),
      const SizedBox(height: 8),
      SheetButton(label: tr('이 기기에서도 지우기', 'Delete from this device too'), danger: true, busy: _busy == false, onTap: _busy == null ? () => _go(false) : null),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
    ]);
  }
}

/// 카카오톡 로고: 노란 바탕 위 검은 타원 말풍선, 왼쪽 아래 꼬리, 안에 노란 TALK 글자
class _KakaoSymbol extends CustomPainter {
  const _KakaoSymbol();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final bubble = Rect.fromLTWH(0, 0, w, h * .8);
    final paint = Paint()
      ..color = const Color(0xFF191919)
      ..isAntiAlias = true;
    canvas.drawOval(bubble, paint);
    final p = Path()
      // 꼬리: 말풍선 아래 왼쪽에서 비스듬히 내려온다
      ..moveTo(w * .27, h * .68)
      ..lineTo(w * .22, h * .98)
      ..lineTo(w * .47, h * .76)
      ..close();
    canvas.drawPath(p, paint);
    // 카톡 앱 아이콘처럼 말풍선 안에 노란 TALK 글자
    final tp = TextPainter(
      text: TextSpan(text: 'TALK', style: TextStyle(color: const Color(0xFFFEE500), fontSize: h * .3, fontWeight: FontWeight.w900, letterSpacing: -.2, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w - tp.width) / 2, (h * .8 - tp.height) / 2));
  }

  @override
  bool shouldRepaint(_KakaoSymbol old) => false;
}

/// 새 비밀번호 규칙: 8자 이상, 영문과 숫자를 모두 넣는다(Supabase 비밀번호 정책과 같게)
bool strongEnoughPassword(String pw) => pw.length >= 8 && RegExp(r'[A-Za-z]').hasMatch(pw) && RegExp(r'[0-9]').hasMatch(pw);
