import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';
import '../../sync/account.dart';
import '../user/settings_ui.dart';
import 'account_sheets.dart';
import 'passport_share.dart';
import 'share_ui.dart';
import 'trip_share_sheet.dart';

/// 유저 탭의 '계정과 공유' 묶음: 로그인·동기화 상태, 여권 공유, 친구 여권 보기, 초대 코드로 참여, 로그아웃
/// 아이폰 설정 모양의 줄([SettingsTile])로 만든다. 유저 탭은 [tiles]·[signOutTiles]를 직접 가져가 검색에도 쓴다.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  /// 계정과 공유 묶음의 줄들
  static List<SettingsTile> tiles(BuildContext context) {
    final c = AppColors.of(context);
    final acc = AccountScope.of(context);
    if (!acc.configured) {
      return [SettingsTile(label: tr('로그인', 'Sign in'), value: tr('준비 중', 'Coming soon'), keywords: const ['account', '계정', 'login'])];
    }
    return [
      if (!acc.signedIn)
        SettingsTile(label: tr('로그인', 'Sign in'), chevron: true, onTap: () => showLoginSheet(context), keywords: const ['account', '계정', 'login'])
      else ...[
        SettingsTile(
          label: acc.accountLabel.isEmpty ? tr('로그인됨', 'Signed in') : acc.accountLabel,
          sub: _status(acc),
          subColor: acc.phase == SyncPhase.error ? SettingsColors.red : null,
          onTap: acc.phase == SyncPhase.syncing ? null : acc.syncNow,
          keywords: [tr('동기화', 'Sync'), tr('계정', 'Account'), tr('지금 맞추기', 'Sync now')],
          trailing: acc.phase == SyncPhase.syncing
              ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.8, color: c.ink2))
              : Text(tr('지금 맞추기', 'Sync now'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: settingsAccent(context))),
        ),
        SettingsTile(label: tr('여권 공유', 'Share passport'), chevron: true, onTap: () => showPassportShareSheet(context)),
        SettingsTile(
          label: tr('초대 코드로 참여', 'Join with invite code'),
          chevron: true,
          keywords: [tr('함께 쓰기', 'Co-write'), tr('여행', 'Trip')],
          onTap: () async {
            final id = await showJoinSheet(context);
            if (id != null && context.mounted) toast(context, tr('함께 쓰는 여행이 홈에 생겼어요', 'The shared trip is now on Home'));
          },
        ),
      ],
      SettingsTile(label: tr('친구 여권 보기', 'View a friend’s passport'), chevron: true, onTap: () => showFriendPassportSheet(context)),
    ];
  }

  /// 로그아웃·탈퇴(로그인했을 때만, 따로 한 묶음)
  static List<SettingsTile> signOutTiles(BuildContext context) => [
        if (AccountScope.of(context).signedIn) ...[
          SettingsTile(label: tr('로그아웃', 'Sign out'), danger: true, center: true, onTap: () => showSignOutSheet(context)),
          SettingsTile(label: tr('탈퇴', 'Delete account'), danger: true, center: true, onTap: () => showSignOutSheet(context, deleteAccount: true)),
        ],
      ];

  /// 묶음 아래 저장 위치 안내
  static String footer(BuildContext context) =>
      AccountScope.of(context).signedIn ? tr('이 기기와 계정에 함께 저장돼요', 'Saved on this device and your account') : tr('이 기기에만 저장돼요', 'Saved on this device only');

  @override
  Widget build(BuildContext context) {
    final out = signOutTiles(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsHeader(tr('계정과 공유', 'Account & sharing')),
      SettingsGroup(children: tiles(context)),
      if (out.isNotEmpty) ...[const SizedBox(height: 28), SettingsGroup(children: out)],
      SettingsFooter(footer(context), center: true),
    ]);
  }

  static String _status(AccountController a) {
    switch (a.phase) {
      case SyncPhase.syncing:
        return tr('맞추는 중…', 'Syncing…');
      case SyncPhase.error:
        return a.error ?? tr('맞추지 못했어요', 'Couldn’t sync');
      default:
        final t = a.lastSynced;
        if (t == null) return tr('자동으로 맞춰요', 'Syncs automatically');
        final m = DateTime.now().difference(t).inMinutes;
        return m < 1 ? tr('방금 맞췄어요', 'Synced just now') : tr('$m분 전에 맞췄어요', 'Synced $m min ago');
    }
  }
}

/// 앱 전체에서 계정 쪽 질문을 띄운다: 처음 로그인 때 합치기 선택, 초대·여권 링크로 들어온 경우
class AccountPrompt extends StatefulWidget {
  const AccountPrompt({super.key, required this.child});
  final Widget child;
  @override
  State<AccountPrompt> createState() => _AccountPromptState();
}

class _AccountPromptState extends State<AccountPrompt> {
  AccountController? _acc;
  bool _asking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a = AccountScope.read(context);
    if (a == _acc) return;
    _acc?.removeListener(_check);
    _acc?.incoming.removeListener(_link);
    _acc = a
      ..addListener(_check)
      ..incoming.addListener(_link);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _check();
      _link();
    });
  }

  @override
  void dispose() {
    _acc?.removeListener(_check);
    _acc?.incoming.removeListener(_link);
    super.dispose();
  }

  Future<void> _check() async {
    final a = _acc;
    if (a == null || !a.needsChoice || _asking || !mounted) return;
    _asking = true;
    await showLinkChoiceSheet(context);
    _asking = false;
  }

  Future<void> _link() async {
    final a = _acc;
    final l = a?.incoming.value;
    if (a == null || l == null || !mounted) return;
    a.incoming.value = null;
    if (l.kind == 'join') {
      final id = await showJoinSheet(context, code: l.code);
      if (id != null && mounted) toast(context, tr('함께 쓰는 여행이 홈에 생겼어요', 'The shared trip is now on Home'));
    } else {
      await showFriendPassportSheet(context, code: l.code);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
