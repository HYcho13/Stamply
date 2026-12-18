import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/lang.dart';
import '../../services/media_files.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../share/account_section.dart';
import 'settings_ui.dart';
import '../world/passport.dart' show exportPassportImage;
import '../../widgets/language_popup.dart';
import '../../widgets/motion.dart';
import '../../widgets/passport_cover_art.dart';

enum _Sub { none, profile, passport }

/// 유저 탭: 프로필, 여행·엽서·나라 수, 앱 설정(화면 모드, 여권 설정).
/// 아이폰 설정 앱 모양: 큰 제목, 검색, 둥근 묶음 카드, 색 아이콘 칸, 꺾쇠, 줄 끝 값(라이트·다크).
class UserView extends StatefulWidget {
  const UserView({super.key, required this.active});
  final bool active;
  @override
  State<UserView> createState() => _UserViewState();
}

class _UserViewState extends State<UserView> {
  _Sub _sub = _Sub.none;
  bool _exporting = false;
  final _search = TextEditingController();
  final _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// 여권 이미지(2026 MY TRIP)를 갤러리에 저장
  Future<void> _export() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    final msg = await exportPassportImage(context);
    if (!mounted) return;
    setState(() => _exporting = false);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  @override
  void didUpdateWidget(UserView old) {
    super.didUpdateWidget(old);
    if (!widget.active) {
      if (_sub != _Sub.none) _sub = _Sub.none;
      _searchFocus.unfocus();
    }
  }

  void _open(_Sub s) {
    _searchFocus.unfocus();
    setState(() => _sub = s);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final pad = MediaQuery.paddingOf(context);
    final bg = c.dark ? Colors.black : c.bg;
    return PopScope(
      canPop: _sub == _Sub.none && _search.text.isEmpty,
      onPopInvokedWithResult: (did, _) {
        if (did) return;
        if (_sub != _Sub.none) {
          setState(() => _sub = _Sub.none);
        } else {
          _search.clear();
          _searchFocus.unfocus();
        }
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a), child: child),
        ),
        child: ColoredBox(
          key: ValueKey(_sub),
          color: bg,
          child: Stack(fit: StackFit.expand, children: [
            ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16, pad.top + (_sub == _Sub.none ? 26 : 8), 16, pad.bottom + 120),
            children: switch (_sub) {
              _Sub.none => _main(context),
              _Sub.profile => _profile(context),
              _Sub.passport => _passport(context),
            },
          ),
            // 위로 밀린 내용이 상태 표시줄 뒤로 비치지 않게 배경색으로 덮는다(아래로 흐리게 사라짐)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: pad.top + 10,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0, pad.top / (pad.top + 10), 1],
                      colors: [bg, bg, bg.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Future<String?> _pick(String prefix) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 88);
    if (x == null) return null;
    return MediaFiles.instance.import(x.path, prefix: prefix);
  }

  String _themeLabel(ThemeMode m) => switch (m) {
        ThemeMode.light => tr('라이트', 'Light'),
        ThemeMode.dark => tr('다크', 'Dark'),
        ThemeMode.system => tr('시스템', 'Auto'),
      };

  /// 앱 설정 묶음들(검색할 때는 이 줄들을 한 묶음으로 모아 거른다)
  List<List<SettingsTile>> _groups(BuildContext context) {
    final c = AppColors.of(context);
    final app = AppScope.of(context);
    return [
      [
        SettingsTile(
          label: tr('화면 모드', 'Appearance'),
          value: _themeLabel(app.themeMode),
          chevron: true,
          keywords: [tr('다크', 'Dark'), tr('라이트', 'Light'), tr('어둡게', 'Dark mode')],
          onTap: () async {
            final m = await showChoicePopup(context,
                title: tr('화면 모드', 'Appearance'), current: app.themeMode, options: [for (final m in [ThemeMode.system, ThemeMode.light, ThemeMode.dark]) (m, _themeLabel(m))]);
            if (m != null) app.update((s) => s.themeMode = m);
          },
        ),
        // 화면 언어: 누르면 유리 팝업에서 고른다. 고르기 전에는 기기 언어를 따른다.
        SettingsTile(
          label: tr('언어', 'Language'),
          value: L10n.lang.label,
          chevron: true,
          keywords: const ['Language', '언어', 'English', '한국어'],
          onTap: () async {
            final l = await showLanguagePopup(context, L10n.lang);
            if (l != null && l != L10n.lang) app.update((s) => s.language = l);
          },
        ),
        // 켜면 화면 전환이 짧게 흐려지기만 하고, 배경 움직임이 멈추고, 영상은 직접 열어 볼 때만 재생된다.
        // 직접 고르기 전에는 기기의 '동작 줄이기' 설정을 따른다.
        SettingsTile(
          label: tr('모션 줄이기', 'Reduce motion'),
          keywords: [tr('애니메이션', 'Animation'), tr('손쉬운 사용', 'Accessibility')],
          trailing: SettingsSwitch(
            value: Motion.of(context),
            onChanged: (v) => app.update((s) => s.reduceMotion = v),
          ),
        ),
      ],
      [
        SettingsTile(
          label: tr('여권 설정', 'Passport'),
          chevron: true,
          keywords: [tr('여권 사진', 'Passport photo'), tr('커버', 'Cover')],
          onTap: () => _open(_Sub.passport),
        ),
        SettingsTile(
          label: tr('여권 이미지로 저장', 'Save passport image'),
          keywords: [tr('사진', 'Photo'), tr('갤러리', 'Gallery')],
          onTap: _export,
          trailing: _exporting ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 1.8, color: c.ink3)) : null,
        ),
      ],
    ];
  }

  List<Widget> _main(BuildContext context) {
    final c = AppColors.of(context);
    final app = AppScope.of(context);
    final home = HomeScope.of(context);
    final q = _search.text.trim();
    final account = AccountSection.tiles(context);
    final signOut = AccountSection.signOutTiles(context);
    final groups = _groups(context);
    const gap = SizedBox(height: 30);

    final head = <Widget>[
      SettingsLargeTitle(tr('설정', 'Settings')),
      const SizedBox(height: 18),
      SettingsSearchField(controller: _search, focus: _searchFocus),
      gap,
    ];

    // 검색 중: 걸리는 줄만 한 묶음으로
    if (q.isNotEmpty) {
      final profile = SettingsTile(
        label: tr('프로필 편집', 'Edit profile'),
        chevron: true,
        keywords: [tr('이름', 'Name'), tr('소개', 'Bio'), tr('사진', 'Photo'), app.name],
        onTap: () => _open(_Sub.profile),
      );
      final hits = [profile, ...groups.expand((g) => g), ...account, ...signOut].where((t) => t.matches(q)).toList();
      return [
        ...head,
        if (hits.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Text(tr('‘$q’에 맞는 설정이 없어요', 'No results for “$q”'), textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: c.ink3)),
          )
        else
          SettingsGroup(children: hits),
      ];
    }

    return [
      ...head,
      // 프로필(아이폰 설정의 계정 카드처럼) + 여행·엽서·나라 수
      SettingsGroup(children: [
        _ProfileTile(onTap: () => _open(_Sub.profile)),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(children: [
            for (final (n, l) in [(home.trips.length, tr('여행', 'Trips')), (home.postcardCount, tr('엽서', 'Postcards')), (home.visited.length, tr('나라', 'Countries'))])
              Expanded(
                child: Column(children: [
                  Text('$n', style: TextStyle(fontSize: 21, height: 1.3, fontWeight: FontWeight.w700, color: c.ink)),
                  const SizedBox(height: 2),
                  Text(l, style: TextStyle(fontSize: 12.5, color: c.ink2)),
                ]),
              ),
          ]),
        ),
      ]),
      for (final g in groups) ...[gap, SettingsGroup(children: g)],
      // 로그인·동기화·여권 공유·함께 쓰기
      gap,
      SettingsHeader(tr('계정과 공유', 'Account & sharing')),
      SettingsGroup(children: account),
      if (signOut.isNotEmpty) ...[gap, SettingsGroup(children: signOut)],
      SettingsFooter(AccountSection.footer(context), center: true),
    ];
  }

  List<Widget> _profile(BuildContext context) {
    final app = AppScope.of(context);
    return [
      SettingsLargeTitle(tr('프로필 편집', 'Edit profile'), back: () => setState(() => _sub = _Sub.none)),
      const SizedBox(height: 22),
      Center(
        child: GestureDetector(
          onTap: () async {
            final p = await _pick('avatar');
            if (p == null) return;
            final old = app.avatarPath;
            app.update((s) => s.avatarPath = p);
            if (old != null) MediaFiles.instance.delete(old);
          },
          child: Column(children: [
            _Avatar(path: app.avatarPath, name: app.name, size: 96),
            const SizedBox(height: 10),
            Text(tr('사진 변경', 'Change photo'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: settingsAccent(context))),
          ]),
        ),
      ),
      const SizedBox(height: 26),
      SettingsGroup(children: [
        // 이름은 여권 제목("{이름}의 여권") 한 줄에 들어가는 만큼만
        _Field(label: tr('이름', 'Name'), hint: tr('이름', 'Name'), max: 20, formatters: const [PassportNameFormatter()], value: app.name, onChanged: (v) => app.update((s) => s.name = v)),
        _Field(label: tr('소개', 'Bio'), hint: tr('한 줄 소개', 'A line about you'), max: 40, value: app.bio, onChanged: (v) => app.update((s) => s.bio = v)),
      ]),
      SettingsFooter(tr('이름은 여권 제목에 들어가요.', 'Your name appears on your passport.')),
    ];
  }

  List<Widget> _passport(BuildContext context) {
    final c = AppColors.of(context);
    final app = AppScope.of(context);
    final cur = coverOf(app.ppCover);
    return [
      SettingsLargeTitle(tr('여권 설정', 'Passport'), back: () => setState(() => _sub = _Sub.none)),
      const SizedBox(height: 22),
      SettingsGroup(children: [
        SettingsTile(
          label: tr('여권 사진', 'Passport photo'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (app.ppPhotoPath != null)
              GestureDetector(
                onTap: () {
                  final old = app.ppPhotoPath;
                  app.update((s) => s.ppPhotoPath = null);
                  if (old != null) MediaFiles.instance.delete(old);
                },
                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(tr('초기화', 'Reset'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: settingsAccent(context)))),
              ),
            GestureDetector(
              onTap: () async {
                final p = await _pick('passport');
                if (p == null) return;
                final old = app.ppPhotoPath;
                app.update((s) => s.ppPhotoPath = p);
                if (old != null) MediaFiles.instance.delete(old);
              },
              child: Container(
                width: 38,
                height: 50,
                decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(6)),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: app.ppPhotoPath == null
                    ? Text('+', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: c.ink2))
                    : Image.file(File(MediaFiles.instance.resolve(app.ppPhotoPath!)), fit: BoxFit.cover, width: 38, height: 50),
              ),
            ),
          ]),
        ),
      ]),
      const SizedBox(height: 30),
      SettingsHeader(tr('커버', 'Cover')),
      SettingsGroup(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(children: [
            Wrap(spacing: 10, runSpacing: 12, alignment: WrapAlignment.center, children: [
              for (final cv in passportCovers)
                Semantics(
                  button: true,
                  selected: cv.id == cur.id,
                  label: cv.label,
                  child: GestureDetector(
                    onTap: () => app.update((s) => s.ppCover = cv.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 52,
                      height: 70,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(7)),
                        boxShadow: cv.id == cur.id
                            ? [BoxShadow(color: c.ink, spreadRadius: 3.5), BoxShadow(color: c.dark ? const Color(0xFF1C1C1E) : Colors.white, spreadRadius: 2)]
                            : [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 6, offset: const Offset(0, 3), spreadRadius: -2)],
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(7)),
                        child: PassportCoverArt(cover: cv),
                      ),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            Text(cur.label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: c.ink2)),
          ]),
        ),
      ]),
    ];
  }
}

/// 묶음 맨 위 프로필 줄: 큰 사진, 이름, 한 줄 소개, 꺾쇠
class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final app = AppScope.of(context);
    return SettingsTile(
      label: app.name.isEmpty ? tr('이름', 'Name') : app.name,
      sub: app.bio.isEmpty ? tr('한 줄 소개', 'A line about you') : app.bio,
      leading: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: _Avatar(path: app.avatarPath, name: app.name, size: 60)),
      chevron: true,
      onTap: onTap,
      subColor: app.bio.isEmpty ? null : c.ink2,
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path, required this.name, required this.size});
  final String? path;
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (path != null) {
      return ClipOval(child: Image.file(File(MediaFiles.instance.resolve(path!)), fit: BoxFit.cover, width: size, height: size));
    }
    // 사진을 고르지 않았으면 이름 머리글자 모노그램(애플 연락처처럼 회색 그라데이션 원에 흰 글자)
    final m = monogram(name);
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFA9AEB8), Color(0xFF878B95)]),
      ),
      alignment: Alignment.center,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: m.isEmpty
            ? Icon(Icons.person_rounded, key: const ValueKey(''), size: size * .58, color: Colors.white)
            : Text(
                m,
                key: ValueKey(m),
                style: TextStyle(fontSize: size * (m.characters.length > 1 ? .38 : .44), fontWeight: FontWeight.w600, letterSpacing: size * .01, color: Colors.white),
              ),
      ),
    );
  }
}

/// 프로필 모노그램 글자: 영문 이름은 첫 단어와 끝 단어의 머리글자 두 개(대문자, 'Ji Min Kim' → 'JK'),
/// 한글 등 다른 이름은 첫 글자 하나('홍길동' → '홍'). 이름이 없으면 ''.
String monogram(String name) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = words.first.characters.first;
  final latin = RegExp(r'^[A-Za-z]$');
  if (!latin.hasMatch(first)) return first;
  final last = words.length > 1 ? words.last.characters.first : '';
  return (first + (latin.hasMatch(last) ? last : '')).toUpperCase();
}

class _Field extends StatefulWidget {
  const _Field({required this.label, required this.hint, required this.max, required this.value, required this.onChanged, this.formatters});
  final String label, hint, value;
  final int max;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String> onChanged;
  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  late final _t = TextEditingController(text: widget.value);
  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SettingsTile(
      label: widget.label,
      trailing: SizedBox(
        width: 220,
        child: TextField(
          controller: _t,
          maxLength: widget.max,
          inputFormatters: widget.formatters,
          textAlign: TextAlign.right,
          style: TextStyle(color: c.ink, fontSize: 17),
          decoration: InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, hintText: widget.hint, hintStyle: TextStyle(color: c.ink3), border: InputBorder.none, counterText: ''),
          onChanged: widget.onChanged,
        ),
      ),
    );
  }
}
