import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../l10n/lang.dart';
import 'liquid_glass.dart';
import 'look.dart';
import 'motion.dart';

/// 언어 고르기 유리 팝업. 고른 언어(닫으면 null)를 돌려준다.
/// 팝업이 다 닫힌 뒤에 돌려주므로, 바로 언어를 바꿔도 [LanguageCrossfade]가 팝업 없는 화면을 찍는다.
Future<AppLang?> showLanguagePopup(BuildContext context, AppLang current) =>
    showChoicePopup(context, title: tr('언어', 'Language'), current: current, options: [for (final l in AppLang.values) (l, l.label)]);

/// 여러 값 중 하나를 고르는 유리 팝업(언어, 화면 모드 등). 고른 값(닫으면 null)을 팝업이 다 닫힌 뒤에 돌려준다.
Future<T?> showChoicePopup<T>(BuildContext context, {required String title, required T current, required List<(T, String)> options}) async {
  final dark = Theme.of(context).brightness == Brightness.dark;
  final ink = dark ? Colors.white : TripLook.ink;
  final picked = await showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('닫기', 'Close'),
    barrierColor: Colors.black.withValues(alpha: .08),
    transitionDuration: Motion.duration(const Duration(milliseconds: 260)),
    transitionBuilder: (c, a, _, child) => Motion.transition(
      a,
      child,
      () => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    ),
    pageBuilder: (c, _, __) => Center(
      child: SizedBox(
        width: 260,
        child: Material(
          type: MaterialType.transparency,
          child: LiquidGlassContainer(
            radius: 26,
            dark: dark,
            tintOpacity: .76,
            reactive: false,
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink)),
              ),
              for (final (l, label) in options)
                Semantics(
                  button: true,
                  selected: l == current,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.pop(c, l),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: l == current ? ink.withValues(alpha: .07) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(children: [
                        Expanded(child: Text(label, style: TextStyle(fontSize: 16, fontWeight: l == current ? FontWeight.w600 : FontWeight.w400, color: ink))),
                        if (l == current) Icon(Icons.check_rounded, size: 20, color: ink),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    ),
  );
  if (picked == null) return null;
  // 팝업이 사라지는 마지막 장면까지 그려진 뒤에 돌려준다
  await WidgetsBinding.instance.endOfFrame;
  return picked;
}

/// 언어를 바꿀 때 화면이 한 번에 바뀌지 않고 부드럽게 넘어가게 한다.
/// 바꾸기 직전 화면을 찍어 새 화면 위에 덮고, 천천히 흐려 없앤다(상태는 그대로).
class LanguageCrossfade extends StatefulWidget {
  const LanguageCrossfade({super.key, required this.child});
  final Widget child;

  @override
  State<LanguageCrossfade> createState() => _LanguageCrossfadeState();
}

class _LanguageCrossfadeState extends State<LanguageCrossfade> with SingleTickerProviderStateMixin {
  final _key = GlobalKey();
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _clear();
    });
  late final _fade = CurvedAnimation(parent: ReverseAnimation(_c), curve: Curves.easeInOutCubic);
  ui.Image? _shot;

  @override
  void initState() {
    super.initState();
    L10n.beforeApply = _capture;
  }

  void _capture() {
    final box = _key.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary || !mounted) return;
    try {
      final shot = box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
      _shot?.dispose();
      setState(() => _shot = shot);
      _c.duration = Motion.reduce ? const Duration(milliseconds: 200) : const Duration(milliseconds: 520);
      _c.forward(from: 0);
    } catch (_) {
      // 찍지 못하면(아직 그려지지 않은 화면 등) 그냥 바로 바꾼다
    }
  }

  void _clear() {
    final s = _shot;
    if (s == null) return;
    setState(() => _shot = null);
    s.dispose();
  }

  @override
  void dispose() {
    if (L10n.beforeApply == _capture) L10n.beforeApply = null;
    _c.dispose();
    _shot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(textDirection: TextDirection.ltr, fit: StackFit.expand, children: [
      RepaintBoundary(key: _key, child: widget.child),
      if (_shot != null)
        Positioned.fill(
          child: IgnorePointer(
            child: FadeTransition(opacity: _fade, child: RawImage(image: _shot, fit: BoxFit.fill)),
          ),
        ),
    ]);
  }
}
