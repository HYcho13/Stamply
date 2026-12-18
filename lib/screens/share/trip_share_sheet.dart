import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../sync/account.dart';
import '../../sync/remote.dart';
import '../../widgets/glass.dart';
import 'account_sheets.dart';
import 'share_ui.dart';

String get _about => tr('초대 코드를 받은 친구는 이 여행 폴더의 일정과 엽서를 같이 쓰고 고칠 수 있어요. 고친 내용은 서로에게 바로 보여요. 코드는 7일 동안 쓸 수 있어요.', 'Friends with the invite code can add and edit plans and postcards in this trip. Changes show up for everyone right away. The code works for 7 days.');

/// 여행 함께 쓰기 시트(홈에서 폴더를 길게 누르면 열린다)
/// 이 폴더에서 나갔으면 true를 돌려준다
Future<bool> showTripShareSheet(BuildContext context, {required String tripId, required String title}) async {
  final acc = AccountScope.read(context);
  if (!acc.configured) {
    toast(context, tr('서버가 아직 설정되지 않았어요', 'The server isn’t set up yet'));
    return false;
  }
  if (!acc.signedIn) {
    await showLoginSheet(context);
    return false;
  }
  return await showGlassSheet<bool>(
        context,
        (sheet) => TripSharePanel(tripId: tripId, title: title, onLeft: () => Navigator.of(sheet).pop(true)),
      ) ??
      false;
}

/// 여행 설정의 '공유' 묶음(유리 카드)
/// 로그인 전에는 '친구 초대'가 로그인을 먼저 열고, 로그인 뒤에는 초대·함께 쓰는 친구를 보여준다.
class TripShareSection extends StatelessWidget {
  const TripShareSection({super.key, required this.tripId, required this.title, required this.onLeft});
  final String tripId, title;

  /// 이 폴더에서 나간 뒤(여행 화면을 닫고 홈으로)
  final VoidCallback onLeft;

  @override
  Widget build(BuildContext context) {
    final acc = AccountScope.maybeOf(context);
    final c = AppColors.of(context);
    return Glass(
      radius: 22,
      padding: const EdgeInsets.all(16),
      tint: c.dark ? const Color(0xFF1C1C1E) : Colors.white,
      opacity: c.dark ? .72 : .7,
      child: acc != null && acc.signedIn
          ? TripSharePanel(key: ValueKey(acc.user?.id), tripId: tripId, title: title, onLeft: onLeft)
          : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SheetHead(tr('공유 폴더', 'Shared folder'), body: tr('친구를 초대하면 이 여행을 같이 쓸 수 있어요. 초대하려면 먼저 로그인해 주세요.', 'Invite friends to work on this trip together. Sign in first to invite.')),
              SheetButton(
                label: tr('친구 초대', 'Invite friends'),
                primary: true,
                onTap: () => acc == null || !acc.configured ? toast(context, tr('서버가 아직 설정되지 않았어요', 'The server isn’t set up yet')) : showLoginSheet(context),
              ),
            ]),
    );
  }
}

/// 초대 코드 만들기·보내기, 함께 쓰는 사람 목록, 내보내기, 나가기
class TripSharePanel extends StatefulWidget {
  const TripSharePanel({super.key, required this.tripId, required this.title, required this.onLeft});
  final String tripId, title;
  final VoidCallback onLeft;
  @override
  State<TripSharePanel> createState() => _TripSharePanelState();
}

class _TripSharePanelState extends State<TripSharePanel> {
  String? _code, _err;
  bool _busy = false;
  List<Member>? _members;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    try {
      final m = await AccountScope.read(context).members(widget.tripId);
      if (mounted) setState(() => _members = m);
    } catch (e) {
      if (mounted) setState(() => _members = const []);
    }
  }

  Future<void> _invite() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      final code = await AccountScope.read(context).inviteCode(widget.tripId);
      if (!mounted) return;
      setState(() => _code = code);
      await _loadMembers();
      await _send();
    } catch (e) {
      if (mounted) setState(() => _err = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => SharePlus.instance.share(ShareParams(
        subject: tr('스탬프리에서 같이 써요', 'Join me on Stamply'),
        text: '${tr('스탬프리에서 "${widget.title}" 여행을 같이 써요!\n'
                '앱의 유저 탭 → 초대 코드로 참여에 이 코드를 넣어 주세요: $_code\n',
                'Let’s plan "${widget.title}" together on Stamply!\n'
                'In the app, go to Me → Join with invite code and enter: $_code\n')}'
            'stamply://join/$_code',
      ));

  Future<void> _leave() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    try {
      await AccountScope.read(context).leaveTrip(widget.tripId);
      if (mounted) widget.onLeft();
    } catch (e) {
      if (mounted) setState(() => _err = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final acc = AccountScope.of(context);
    final me = acc.user?.id;
    final iOwn = _members?.any((m) => m.userId == me && m.isOwner) ?? false;
    // 나를 뺀 사람들: 한 명이라도 있으면 '함께 쓰는 친구'로 프로필을 보여준다
    final friends = [for (final m in _members ?? const <Member>[]) if (m.userId != me) m];
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SheetHead(tr('공유 폴더', 'Shared folder'), body: _about),
      if (_code != null) ...[
        CodeBox(_code!),
        const SizedBox(height: 10),
        SheetButton(label: tr('초대 코드 다시 보내기', 'Send invite code again'), primary: true, onTap: _send),
      ] else
        SheetButton(label: tr('친구 초대', 'Invite friends'), primary: true, busy: _busy, onTap: _invite),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
      if (friends.isNotEmpty) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Text(tr('함께 쓰는 친구', 'Members'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink2)),
        ),
        for (final m in friends)
          _FriendProfile(
            member: m,
            onRemove: iOwn && !m.isOwner
                ? () async {
                    await acc.removeMember(widget.tripId, m.userId);
                    await _loadMembers();
                  }
                : null,
          ),
      ],
      if (_members != null && !iOwn && (_members!.length > 1))
        Padding(
          padding: const EdgeInsets.only(top: 14),
          child: SheetButton(label: tr('이 공유 폴더에서 나가기', 'Leave this shared folder'), danger: true, busy: _busy, onTap: _leave),
        ),
    ]);
  }
}

/// 함께 쓰는 친구 한 명의 프로필: 이름 첫 글자 동그라미, 이름, 역할
class _FriendProfile extends StatelessWidget {
  const _FriendProfile({required this.member, this.onRemove});
  final Member member;

  /// 내가 만든 폴더면 내보낼 수 있다
  final VoidCallback? onRemove;

  /// 이름마다 늘 같은 부드러운 색(사진 없는 프로필 동그라미)
  static const _tones = [Color(0xFFFFD8CC), Color(0xFFFFE7B8), Color(0xFFD5F0DA), Color(0xFFCFE8F2), Color(0xFFD6E2FF), Color(0xFFE6D9F7)];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final name = member.name.trim().isEmpty ? tr('이름 없는 친구', 'Unnamed friend') : member.name.trim();
    final tone = _tones[member.userId.codeUnits.fold<int>(0, (a, b) => a + b) % _tones.length];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.dark ? tone.withValues(alpha: .28) : tone,
            border: Border.all(color: Colors.white.withValues(alpha: c.dark ? .14 : .9), width: 1.5),
          ),
          child: Text(name.characters.first, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.dark ? c.ink : const Color(0xFF3A3A3F))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: c.ink), overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(member.isOwner ? tr('이 폴더를 만든 친구', 'Owner') : tr('함께 쓰는 중', 'Member'), style: TextStyle(fontSize: 12.5, color: c.ink3)),
          ]),
        ),
        if (onRemove != null)
          GestureDetector(
            onTap: onRemove,
            child: Padding(padding: const EdgeInsets.all(4), child: Text(tr('내보내기', 'Remove'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.ink2))),
          ),
      ]),
    );
  }
}

/// 초대 코드로 여행에 참여. 들어간 여행 id를 돌려준다.
Future<String?> showJoinSheet(BuildContext context, {String? code}) {
  final acc = AccountScope.read(context);
  if (!acc.signedIn) {
    toast(context, tr('친구 여행에 참여하려면 먼저 로그인해주세요', 'Sign in to join a friend’s trip'));
    return showLoginSheet(context).then((_) => null);
  }
  return showGlassSheet<String>(context, (_) => _Join(code: code));
}

class _Join extends StatefulWidget {
  const _Join({this.code});
  final String? code;
  @override
  State<_Join> createState() => _JoinState();
}

class _JoinState extends State<_Join> {
  late final _t = TextEditingController(text: widget.code ?? '');
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final nav = Navigator.of(context);
    try {
      final id = await AccountScope.read(context).join(_t.text);
      if (mounted) nav.pop(id);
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
      SheetHead(tr('초대 코드로 참여', 'Join with invite code'), body: tr('친구에게 받은 6자리 코드를 넣으면 그 여행이 홈에 생기고 같이 쓸 수 있어요.', 'Enter the 6-character code from your friend to add their trip to Home.')),
      TextField(
        controller: _t,
        autofocus: widget.code == null,
        textCapitalization: TextCapitalization.characters,
        maxLength: 6,
        textAlign: TextAlign.center,
        style: TextStyle(color: c.ink, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 6),
        decoration: sheetField(context, 'ABC123'),
        onSubmitted: (_) => _join(),
      ),
      if (_err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF3B30), fontSize: 13.5))),
      const SizedBox(height: 12),
      SheetButton(label: tr('참여하기', 'Join'), primary: true, busy: _busy, onTap: _join),
    ]);
  }
}
