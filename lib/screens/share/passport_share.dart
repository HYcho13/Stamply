import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../../sync/account.dart';
import '../world/passport.dart';
import 'account_sheets.dart';
import 'share_ui.dart';

/// 공유할 여권 요약: 이름, 커버, 지도 색, 다녀온 나라와 그 여행 이름(사진·일정은 넣지 않는다)
Map<String, dynamic> passportSnapshot(AppSettings app, HomeStore home) => {
      'v': 1,
      'name': app.name,
      'cover': app.ppCover,
      'mapColor': app.mapColor?.toARGB32(),
      'trips': [
        for (final s in home.trips)
          if (s.visited.isNotEmpty) {'title': s.trip.title, 'country': s.trip.country, 'visited': s.visited},
      ],
    };

/// 여권 공유 시트: 켜면 코드가 생기고, 끄면 친구가 더는 볼 수 없다
Future<void> showPassportShareSheet(BuildContext context) {
  final acc = AccountScope.read(context);
  if (!acc.signedIn) return showLoginSheet(context);
  return showGlassSheet<void>(context, (_) => const _PassportShare());
}

class _PassportShare extends StatefulWidget {
  const _PassportShare();
  @override
  State<_PassportShare> createState() => _PassportShareState();
}

class _PassportShareState extends State<_PassportShare> {
  String? _code, _err;
  bool _loading = true, _busy = false;

  @override
  void initState() {
    super.initState();
    AccountScope.read(context).passportCode().then((c) {
      if (mounted) setState(() => _code = c);
    }).catchError((Object e) {
      if (mounted) setState(() => _err = friendlyError(e));
    }).whenComplete(() {
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await f();
    } catch (e) {
      if (mounted) setState(() => _err = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish() async {
    final acc = AccountScope.read(context);
    final snap = passportSnapshot(AppScope.read(context), HomeScope.read(context));
    final code = await acc.sharePassport(snap);
    if (mounted) setState(() => _code = code);
  }

  Future<void> _send() => SharePlus.instance.share(ShareParams(
        subject: tr('내 스탬프리 여권', 'My Stamply passport'),
        text: '${tr('내 여행 여권을 구경해요! 스탬프리 유저 탭 → 친구 여권 보기에 이 코드를 넣어 주세요: $_code', 'Take a look at my travel passport! In Stamply, go to Me → View a friend’s passport and enter this code: $_code')}\nstamply://passport/$_code',
      ));

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(tr('여권 공유', 'Share passport'), body: tr('코드를 받은 친구가 내 여권(다녀온 나라, 도장, 여행 이름)을 볼 수 있어요. 사진과 일정은 보이지 않아요.', 'Friends with the code can see your passport (countries, stamps, trip names). Photos and plans stay private.')),
      if (_loading)
        const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
      else if (_code == null)
        SheetButton(label: tr('여권 공유 켜기', 'Turn on passport sharing'), primary: true, busy: _busy, onTap: () => _run(_publish))
      else ...[
        CodeBox(_code!),
        const SizedBox(height: 10),
        SheetButton(label: tr('코드 보내기', 'Send code'), primary: true, onTap: _send),
        const SizedBox(height: 8),
        SheetButton(label: tr('지금 여권으로 새로 고치기', 'Refresh with my current passport'), busy: _busy, onTap: () => _run(_publish)),
        const SizedBox(height: 8),
        SheetButton(
          label: tr('공유 끄기', 'Turn off sharing'),
          danger: true,
          onTap: _busy
              ? null
              : () => _run(() async {
                    await AccountScope.read(context).stopPassportShare();
                    if (mounted) setState(() => _code = null);
                  }),
        ),
      ],
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
      if (_code != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text(tr('새 여행을 다녀오면 "새로 고치기"를 눌러야 친구에게도 보여요.', 'After a new trip, tap "Refresh" so friends can see it.'), style: TextStyle(fontSize: 12.5, color: c.ink3)),
        ),
    ]);
  }
}

/// 친구 여권 보기: 코드를 넣으면 친구 여권이 열린다(로그인하지 않아도 된다)
Future<void> showFriendPassportSheet(BuildContext context, {String? code}) async {
  final acc = AccountScope.read(context);
  if (!acc.configured) {
    toast(context, tr('서버가 아직 설정되지 않았어요', 'The server isn’t set up yet'));
    return;
  }
  final snap = await showGlassSheet<Map<String, dynamic>>(context, (_) => _FriendCode(code: code));
  if (snap == null || !context.mounted) return;
  await openFriendPassport(context, snap);
}

class _FriendCode extends StatefulWidget {
  const _FriendCode({this.code});
  final String? code;
  @override
  State<_FriendCode> createState() => _FriendCodeState();
}

class _FriendCodeState extends State<_FriendCode> {
  late final _t = TextEditingController(text: widget.code ?? '');
  bool _busy = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    if (widget.code != null) WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final nav = Navigator.of(context);
    try {
      final snap = await AccountScope.read(context).friendPassport(_t.text);
      if (!mounted) return;
      if (snap == null) {
        setState(() => _err = tr('코드가 없거나 공유가 꺼져 있어요', 'No such code, or sharing is off'));
      } else {
        nav.pop(snap);
      }
    } catch (e) {
      if (mounted) setState(() => _err = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(tr('친구 여권 보기', 'View a friend’s passport'), body: tr('친구에게 받은 여권 코드를 넣어 주세요.', 'Enter the passport code from your friend.')),
      TextField(
        controller: _t,
        autofocus: widget.code == null,
        textCapitalization: TextCapitalization.characters,
        maxLength: 8,
        textAlign: TextAlign.center,
        style: TextStyle(color: c.ink, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 6),
        decoration: sheetField(context, 'ABCD1234'),
        onSubmitted: (_) => _open(),
      ),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
      const SizedBox(height: 12),
      SheetButton(label: tr('여권 열기', 'Open passport'), primary: true, busy: _busy, onTap: _open),
    ]);
  }
}

/// 친구 여권을 내 여권과 같은 화면(PassportScreen)으로 연다. 친구 설정과 여행 요약을 담은 범위로 감싸서 보여줄 뿐,
/// 내 기기 기록에는 아무것도 쓰지 않는다.
Future<void> openFriendPassport(BuildContext context, Map<String, dynamic> snap) {
  final settings = AppSettings(null)
    ..themeMode = AppScope.read(context).themeMode
    ..name = snap['name'] as String? ?? ''
    ..ppCover = snap['cover'] as String? ?? 'navy'
    ..mapColor = snap['mapColor'] == null ? null : Color((snap['mapColor'] as num).toInt());
  final home = _FriendHome(HomeScope.read(context).repo);
  home.trips = [
    for (final (i, t) in (snap['trips'] as List? ?? const []).indexed)
      TripSummary(
        trip: Trip(id: 'friend-$i', title: (t as Map)['title'] as String? ?? '', country: t['country'] as String?),
        postcardCount: 0,
        itemCount: 0,
        covers: const [],
        visited: {for (final e in (t['visited'] as Map? ?? const {}).entries) e.key as String: e.value as String},
      ),
  ];
  final done = Navigator.of(context, rootNavigator: true).push<void>(PageRouteBuilder(
    opaque: false,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, __, ___) => AppScope(settings: settings, child: HomeScope(store: home, child: const PassportScreen())),
    transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
  ));
  // 닫히는 전환이 끝난 뒤에 정리한다
  return done.whenComplete(() => Future.delayed(const Duration(seconds: 1), () {
        home.dispose();
        settings.dispose();
      }));
}

/// 친구 여권용 홈 요약: 받은 요약만 담고, 내 기기 DB는 읽지 않는다
class _FriendHome extends HomeStore {
  _FriendHome(super.repo);
  @override
  Future<void> load() async {}
}
