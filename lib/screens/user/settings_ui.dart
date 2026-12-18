import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../state/app_settings.dart';

/// 아이폰 설정 앱 모양의 부품: 큰 제목, 검색 알약, 둥근 묶음 카드, 색 아이콘 칸, 꺾쇠, 줄 끝 값.

/// 설정 부품이 따를 밝기를 정한다(여행 꾸미기처럼 배경이 따로 있는 화면). 없으면 앱 화면 모드를 따른다.
class SettingsDark extends InheritedWidget {
  const SettingsDark({super.key, required this.dark, required super.child});
  final bool dark;
  @override
  bool updateShouldNotify(SettingsDark old) => old.dark != dark;
}

AppColors _colors(BuildContext context) {
  final o = context.dependOnInheritedWidgetOfExactType<SettingsDark>();
  return o == null ? AppColors.of(context) : AppColors(o.dark);
}

/// 설정 화면의 포인트 색: 라이트는 검정, 다크는 흰색(체크, 스위치, 글자 단추)
Color settingsAccent(BuildContext context) => _colors(context).ink;

/// 포인트 색 스위치. 다크에서 켜면 흰 바탕이라 손잡이를 검게 둔다.
class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    return CupertinoSwitch(
      value: value,
      activeTrackColor: c.ink,
      thumbColor: c.dark && value ? const Color(0xFF1C1C1E) : Colors.white,
      onChanged: onChanged,
    );
  }
}

/// 설정 아이콘 색(iOS 시스템 색)
class SettingsColors {
  static const blue = Color(0xFF007AFF);
  static const green = Color(0xFF34C759);
  static const orange = Color(0xFFFF9500);
  static const red = Color(0xFFFF3B30);
  static const pink = Color(0xFFFF2D55);
  static const indigo = Color(0xFF5856D6);
  static const teal = Color(0xFF30B0C7);
  static const gray = Color(0xFF8E8E93);
}

/// 묶음 카드와 검색 알약이 같이 쓰는 면 색·테두리·그림자
BoxDecoration settingsSurface(AppColors c, double radius) => BoxDecoration(
      color: c.dark ? const Color(0xFF1C1C1E) : Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: c.dark ? Colors.white.withValues(alpha: .09) : Colors.white, width: .8),
    );

Color _separator(AppColors c) => c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .1);

/// 큰 제목(왼쪽) + 오른쪽 부품. [back]이 있으면 위에 '‹ 설정' 뒤로 가기 줄이 생긴다.
class SettingsLargeTitle extends StatelessWidget {
  const SettingsLargeTitle(this.title, {super.key, this.trailing, this.back, this.backLabel});
  final String title;
  final Widget? trailing;
  final VoidCallback? back;
  final String? backLabel;
  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (back != null)
        Semantics(
          button: true,
          label: tr('뒤로', 'Back'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: back,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 16, 10),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(CupertinoIcons.chevron_back, size: 24, color: c.ink),
                Text(backLabel ?? tr('설정', 'Settings'), style: TextStyle(fontSize: 17, color: c.ink)),
              ]),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(children: [
          Expanded(child: Text(title, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700, letterSpacing: -.5, height: 1.2, color: c.ink))),
          if (trailing != null) trailing!,
        ]),
      ),
    ]);
  }
}

/// 검색 알약(돋보기, 자리 글자, 지우기 단추)
class SettingsSearchField extends StatelessWidget {
  const SettingsSearchField({super.key, required this.controller, required this.focus});
  final TextEditingController controller;
  final FocusNode focus;
  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    final hint = c.dark ? const Color(0xFF8E8E93) : const Color(0xFF8A8A8E);
    return Container(
      height: 48,
      decoration: settingsSurface(c, 24),
      padding: const EdgeInsets.only(left: 16, right: 6),
      child: Row(children: [
        Icon(CupertinoIcons.search, size: 21, color: hint),
        const SizedBox(width: 9),
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focus,
            textInputAction: TextInputAction.search,
            cursorColor: c.ink,
            style: TextStyle(fontSize: 17, color: c.ink),
            decoration: InputDecoration(isDense: true, contentPadding: EdgeInsets.zero, border: InputBorder.none, hintText: tr('검색', 'Search'), hintStyle: TextStyle(fontSize: 17, color: hint)),
          ),
        ),
        ListenableBuilder(
          listenable: controller,
          builder: (_, __) => controller.text.isEmpty
              ? const SizedBox(width: 10)
              : Semantics(
                  button: true,
                  label: tr('지우기', 'Clear'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: controller.clear,
                    child: Padding(padding: const EdgeInsets.all(10), child: Icon(CupertinoIcons.xmark_circle_fill, size: 18, color: hint)),
                  ),
                ),
        ),
      ]),
    );
  }
}

/// 묶음 위의 작은 회색 제목
class SettingsHeader extends StatelessWidget {
  const SettingsHeader(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
        child: Text(text, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: color ?? _colors(context).ink2)),
      );
}

/// 묶음 아래의 작은 회색 설명
class SettingsFooter extends StatelessWidget {
  const SettingsFooter(this.text, {super.key, this.center = false, this.color});
  final String text;
  final Color? color;
  final bool center;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
        child: Text(text, textAlign: center ? TextAlign.center : TextAlign.start, style: TextStyle(fontSize: 13, height: 1.35, color: color ?? _colors(context).ink3)),
      );
}

/// 둥근 묶음 카드. 줄 사이에 얇은 선을 긋는다(아이콘이 있으면 글자 시작점부터).
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    return Container(
      decoration: settingsSurface(c, 26),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, w) in children.indexed) ...[
          if (i > 0) Padding(padding: EdgeInsets.only(left: w is SettingsTile && w.icon != null ? 62 : 18, right: 10), child: Container(height: .6, color: _separator(c))),
          w,
        ],
      ]),
    );
  }
}

/// 둥근 네모 아이콘 칸(시안 참고: 밝은 면 위 색 아이콘, 다크에선 어두운 면)
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, this.color, {super.key});
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: c.dark ? const Color(0xFF2C2C2E) : Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.dark ? Colors.white.withValues(alpha: .08) : Colors.black.withValues(alpha: .08), width: .6),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 19, color: color),
    );
  }
}

/// 설정 한 줄: [아이콘] 이름(+작은 설명) … 값 [끝 부품] [꺾쇠]. 누르면 회색으로 잠깐 눌린다.
class SettingsTile extends StatefulWidget {
  const SettingsTile({
    super.key,
    required this.label,
    this.icon,
    this.iconColor = SettingsColors.blue,
    this.sub,
    this.subColor,
    this.value,
    this.trailing,
    this.chevron = false,
    this.onTap,
    this.danger = false,
    this.center = false,
    this.keywords = const [],
    this.leading,
  });
  final String label;
  final IconData? icon;
  final Color iconColor;
  final String? sub;
  final Color? subColor;
  final String? value;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;
  final bool danger, center;

  /// 검색에 함께 걸리는 말(이름 말고)
  final List<String> keywords;

  /// 아이콘 칸 대신 그릴 부품(프로필 사진 등)
  final Widget? leading;

  /// 검색어가 이 줄에 걸리는지(대소문자, 띄어쓰기 무시)
  bool matches(String q) {
    String n(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final k = n(q);
    if (k.isEmpty) return true;
    return [label, ...keywords].any((s) => n(s).contains(k));
  }

  @override
  State<SettingsTile> createState() => _SettingsTileState();
}

class _SettingsTileState extends State<SettingsTile> {
  bool _down = false;

  void _press(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = _colors(context);
    final w = widget;
    final value = c.dark ? const Color(0xFF8E8E93) : const Color(0xFF8A8A8E);
    final label = Text(
      w.label,
      overflow: TextOverflow.ellipsis,
      textAlign: w.center ? TextAlign.center : TextAlign.start,
      style: TextStyle(fontSize: 17, color: w.danger ? SettingsColors.red : c.ink),
    );
    return Semantics(
      button: w.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: w.onTap,
        onTapDown: (_) => _press(true),
        onTapUp: (_) => _press(false),
        onTapCancel: () => _press(false),
        child: AnimatedContainer(
          duration: Duration(milliseconds: _down ? 0 : 260),
          color: _down ? (c.dark ? Colors.white.withValues(alpha: .08) : Colors.black.withValues(alpha: .06)) : Colors.transparent,
          constraints: const BoxConstraints(minHeight: 54),
          padding: EdgeInsets.fromLTRB(w.icon != null || w.leading != null ? 14 : 18, 9, 14, 9),
          child: Row(children: [
            if (w.leading != null) ...[w.leading!, const SizedBox(width: 14)] else if (w.icon != null) ...[SettingsIcon(w.icon!, w.iconColor), const SizedBox(width: 16)],
            Expanded(
              child: w.sub == null
                  ? label
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      label,
                      const SizedBox(height: 2),
                      Text(w.sub!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, color: w.subColor ?? value)),
                    ]),
            ),
            if (w.value != null) ...[
              const SizedBox(width: 10),
              Text(w.value!, style: TextStyle(fontSize: 17, color: value)),
            ],
            if (w.trailing != null) ...[const SizedBox(width: 10), w.trailing!],
            if (w.chevron) ...[
              const SizedBox(width: 8),
              Icon(CupertinoIcons.chevron_forward, size: 17, color: c.dark ? const Color(0xFF5A5A5F) : const Color(0xFFBCBCC0)),
            ],
          ]),
        ),
      ),
    );
  }
}
