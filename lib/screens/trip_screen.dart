
import 'package:flutter/material.dart';
import '../l10n/lang.dart';
import '../widgets/liquid_glass.dart';

import '../models/models.dart';
import '../state/app_settings.dart';
import '../state/trip_store.dart';
import '../widgets/line_icon.dart';
import '../widgets/look.dart';
import '../widgets/motion.dart';
import 'collage/collage_view.dart';
import 'home/trip_route.dart';
import 'postcards/postcard_stack.dart';
import 'schedule/schedule_view.dart';
import 'settings/theme_settings.dart';

/// 여행 하나: 상단 아이콘 탭으로 스케줄 · 콜라주 · 엽서 · 꾸미기를 오간다.
class TripScreen extends StatefulWidget {
  const TripScreen({super.key});
  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  TripTab _tab = TripTab.schedule;
  void _go(TripTab t) => setState(() => _tab = t);

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final theme = _tab == TripTab.settings ? TabTheme() : store.themes[_tab]!;
    final appDark = appDarkOf(context);
    final photos = [for (final c in store.cards) ...c.card!.media];
    // 머리글(탭 바 위 18 + 44, 제목 위 14 + 32pt 한 줄)이 끝나는 높이
    final headerH = MediaQuery.paddingOf(context).top + 18 + 44 + 14 + MediaQuery.textScalerOf(context).scale(32) * 1.15;
    return TripLook(
      theme: theme,
      appDark: appDark,
      child: Builder(builder: (context) {
        final look = TripLook.of(context);
        return Scaffold(
          backgroundColor: appDark ? const Color(0xFF111114) : const Color(0xFFF2F2F5),
          body: Stack(children: [
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: store.focusMedia,
                builder: (_, focus, __) => TripBackground(theme: theme, photos: photos, focus: focus, dim: _tab == TripTab.postcards, appDark: appDark),
              ),
            ),
            // 콜라주는 화면 전체를 쓴다: 머리글 뒤까지 판을 깔고, 머리글 아래로 지나가는 사진은 흐리게
            // (머리글 흐림은 콜라주 안에서 판 위·단추 아래에 깐다)
            if (_tab == TripTab.collage) Positioned.fill(child: CollageView(topInset: headerH)),
            SafeArea(
              bottom: false,
              child: Column(children: [
                // 시안의 .hdr: 위 18, 옆 20, 줄 높이 44
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 18, 20, 0),
                  child: SizedBox(
                    height: 44,
                    child: Stack(alignment: Alignment.center, children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          button: true,
                          label: tr('여행 목록으로', 'Back to trips'),
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => Navigator.of(context).maybePop(),
                            child: SizedBox(width: 44, height: 44, child: Center(child: LineIcon(LineIcons.back, color: look.onBg))),
                          ),
                        ),
                      ),
                      _Segment(tab: _tab, onTap: _go),
                    ]),
                  ),
                ),
                // 여행 꾸미기에서는 여행 제목을 숨긴다: 부드럽게 사라지며 자리를 접고, 돌아오면 다시 나타난다
                TweenAnimationBuilder<double>(
                  tween: Tween(end: _tab == TripTab.settings ? 0 : 1),
                  duration: Motion.duration(const Duration(milliseconds: 520)),
                  curve: Curves.easeInOutCubic,
                  // 숨겨진 동안은 홈으로 돌아갈 때 제목이 날아가지 않는다
                  child: HeroMode(
                    enabled: _tab != TripTab.settings,
                    child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TripTitle(
                      tripId: store.trip.id,
                      title: store.title,
                      style: look.glass(TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -.64, height: 1.15, color: look.onBg)),
                    ),
                  ),
                  ),
                  builder: (_, t, child) => ClipRect(
                    child: Align(
                      alignment: Alignment.topCenter,
                      heightFactor: t,
                      // 글자는 접히는 것보다 조금 먼저 사라지고, 펼쳐진 뒤에 마저 나타난다
                      child: Opacity(opacity: Curves.easeIn.transform(t), child: child),
                    ),
                  ),
                ),
                Expanded(
                  child: switch (_tab) {
                    TripTab.schedule => const ScheduleView(),
                    TripTab.collage => const SizedBox.expand(),
                    TripTab.postcards => const PostcardStack(),
                    TripTab.settings => const ThemeSettings(),
                  },
                ),
              ]),
            ),
          ]),
        );
      }),
    );
  }
}

/// 유리 세그먼트: 반투명 흰 바탕 + 흐림 + 얇은 테두리, 고른 칸은 거의 불투명한 흰 알약
class _Segment extends StatelessWidget {
  const _Segment({required this.tab, required this.onTap});
  final TripTab tab;
  final ValueChanged<TripTab> onTap;
  static List<(TripTab, LineIconData, String)> get _items => [
    (TripTab.schedule, LineIcons.schedule, tr('스케줄', 'Schedule')),
    (TripTab.collage, LineIcons.collage, tr('콜라주', 'Collage')),
    (TripTab.postcards, LineIcons.postcards, tr('엽서', 'Postcards')),
    (TripTab.settings, LineIcons.sliders, tr('이 여행 꾸미기', 'Style this trip')),
  ];

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final dark = look.dark;
    // 상단 바: 리퀴드 글래스(배경 밝기에 맞춰 라이트·다크 유리)
    return LiquidGlassContainer(
      radius: 12,
      dark: dark,
      tintOpacity: dark ? .32 : .4,
      padding: const EdgeInsets.all(2),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final (t, icon, label) in _items)
                Semantics(
                  selected: t == tab,
                  button: true,
                  label: label,
                  child: GestureDetector(
                    onTap: () => onTap(t),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 52,
                      height: 30,
                      decoration: BoxDecoration(
                        color: t == tab ? (dark ? Colors.white.withValues(alpha: .24) : Colors.white.withValues(alpha: .95)) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: t == tab && !dark ? [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 4, offset: const Offset(0, 1))] : null,
                      ),
                      child: Center(child: LineIcon(icon, color: dark ? const Color(0xFFF5F5F7) : TripLook.ink)),
                    ),
                  ),
                ),
            ]),
    );
  }
}
