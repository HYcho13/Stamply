import 'package:flutter/material.dart';
import '../../l10n/lang.dart';
import '../../widgets/glass.dart';
import '../../widgets/liquid_glass.dart';

import '../../models/models.dart';
import '../../services/journey.dart';
import '../../services/journey_seen.dart';
import '../journey/journey_cinematic.dart';
import '../../state/trip_store.dart';
import '../../widgets/look.dart';
import 'add_sheet.dart';
import 'curved_wheel.dart';
import 'editor_page.dart';

/// 스케줄 탭: 날짜 탭 + 하루치 커브드 휠 + 유리 추가 버튼
class ScheduleView extends StatefulWidget {
  const ScheduleView({super.key});
  @override
  State<ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<ScheduleView> {
  String? _day;
  String? _focusId;
  Animation<double>? _editAnim; // 편집 창이 열린 동안의 전환 진행도
  String? _editId;

  void _open(TripItem item, double wheelTop, double cardTop, TabTheme theme) {
    final route = editorRoute(
      store: TripScope.read(context),
      item: item,
      theme: theme,
      regionTop: wheelTop,
      cardTop: cardTop,
      onDone: (id) => setState(() => _focusId = id),
    );
    Navigator.of(context).push(route);
    final anim = route.animation!;
    anim.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && mounted && _editAnim == anim) {
        setState(() {
          _editAnim = null;
          _editId = null;
        });
      }
    });
    setState(() {
      _editAnim = anim;
      _editId = item.id;
    });
  }

  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final look = TripLook.of(context);
    final days = store.days;
    if (_day == null || !days.contains(_day)) _day = store.startDay(DateTime.now());
    final day = _day!;
    final items = day.isEmpty ? const <TripItem>[] : store.itemsOf(day);

    return Column(children: [
      _DayTabs(
          days: days,
          selected: day,
          today: _today,
          onTap: (d) => setState(() {
                _day = d;
                _focusId = null;
              })),
      Expanded(
        child: Stack(children: [
          if (items.isEmpty)
            Center(
                child: Text(tr('이 날은 아직 일정이 없어요\n아래 + 버튼으로 추가해보세요', 'No plans for this day yet\nTap + below to add one'),
                    textAlign: TextAlign.center, style: TextStyle(color: look.onBgSoft, height: 1.5)))
          else
            Positioned.fill(
              child: CurvedWheel(
                key: ValueKey(day),
                items: items,
                initialIndex: day == _today ? store.startIndex(day) : 0,
                focusId: _focusId,
                parting: _editAnim,
                partId: _editId,
                onOpen: (item, wheelTop, cardTop) => _open(item, wheelTop, cardTop, look.theme),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 28,
            child: Center(
              child: _HideWhileEditing(
                animation: _editAnim,
                // 모든 일정을 체크했고 아직 시네마틱을 보지 않았으면 + 자리에 "여행 마치기"
                child: ListenableBuilder(
                  listenable: JourneySeen.instance,
                  builder: (context, _) => AnimatedSwitcher(
                    duration: const Duration(milliseconds: 380),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .7, end: 1.0).animate(a), child: c)),
                    child: allItemsDone(store.items) && !JourneySeen.instance.has(store.trip.id)
                        ? SizedBox(
                            key: const ValueKey('finish'),
                            height: 60,
                            child: Center(child: _FinishButton(onTap: () => Navigator.of(context).push(journeyCinematicRoute(store: store, appDark: look.appDark)))),
                          )
                        // 일정을 모두 마친 여행에는 + 단추를 두지 않는다
                        : allItemsDone(store.items)
                        ? const SizedBox(key: ValueKey('done'), width: 60, height: 60)
                        : _GlassAddButton(
                            key: const ValueKey('add'),
                            // 포인트 색과 상관없이 늘 같은 무채색 단추
                            color: look.dark ? Colors.white : const Color(0xFF1D1D1F),
                            onTap: () async {
                              final item = await showAddSheet(context, day: day);
                              if (item != null) {
                                setState(() {
                                  _day = item.day;
                                  _focusId = item.id;
                                });
                              }
                            },
                          ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _DayTabs extends StatelessWidget {
  const _DayTabs({required this.days, required this.selected, required this.today, required this.onTap});
  final List<String> days;
  final String selected, today;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return SizedBox(
      height: 70,
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            for (final d in days)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  GestureDetector(onTap: () => onTap(d), child: _DayCircle(label: '${d.substring(5, 7)}/${d.substring(8, 10)}', on: d == selected, look: look)),
                  const SizedBox(height: 4),
                  Container(width: 4, height: 4, decoration: BoxDecoration(shape: BoxShape.circle, color: d == today ? look.onBg : Colors.transparent)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

/// 부드러운 유리 날짜 버튼. 선택된 날짜는 포인트 색.
class _DayCircle extends StatelessWidget {
  const _DayCircle({required this.label, required this.on, required this.look});
  final String label;
  final bool on;
  final TripLook look;
  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: BackdropFilter(
        filter: glassFilter(22),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? look.accent : Colors.white.withValues(alpha: look.dark ? .12 : .22),
            border: Border.all(color: Colors.white.withValues(alpha: on ? .25 : (look.dark ? .3 : .7)), width: .6),
          ),
          child: Text(label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: on ? look.onAccent : look.onBg,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
        ),
      ),
    );
  }
}

class _GlassAddButton extends StatelessWidget {
  const _GlassAddButton({super.key, required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tr('일정 추가', 'Add plan'),
      child: GestureDetector(
        onTap: onTap,
        // 떠 있는 단추: 리퀴드 글래스 구슬
        child: LiquidGlassContainer(
          radius: 30,
          dark: TripLook.of(context).dark,
          tintOpacity: TripLook.of(context).dark ? .3 : .28,
          pressDepth: .08,
          child: SizedBox(width: 60, height: 60, child: Icon(Icons.add_rounded, size: 28, color: color)),
        ),
      ),
    );
  }
}

/// 일정을 모두 끝내면 나타나는 "여행 마치기" 단추(포인트 색, 톡 튀어나온다)
class _FinishButton extends StatelessWidget {
  const _FinishButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(opacity: t.clamp(0.0, 1.0), child: Transform.scale(scale: .6 + .4 * t, child: child)),
      child: Semantics(
        button: true,
        label: tr('여행 마치기', 'Finish trip'),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: BoxDecoration(
              color: look.accent,
              borderRadius: BorderRadius.circular(23),
              border: Border.all(color: Colors.white.withValues(alpha: .35), width: .6),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 18, offset: const Offset(0, 6))],
            ),
            child: Center(widthFactor: 1, child: Text(tr('여행 마치기', 'Finish trip'), style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: look.onAccent, letterSpacing: -.2))),
          ),
        ),
      ),
    );
  }
}

/// 편집 중에는 추가 버튼이 작아지며 사라진다(시안: opacity 0, scale .6)
class _HideWhileEditing extends StatelessWidget {
  const _HideWhileEditing({required this.animation, required this.child});
  final Animation<double>? animation;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final a = animation;
    if (a == null) return child;
    return AnimatedBuilder(
      animation: a,
      child: child,
      builder: (context, child) {
        final p = editorPartCurve.transform(a.value);
        return IgnorePointer(
          ignoring: p > 0,
          child: Opacity(opacity: 1 - p, child: Transform.scale(scale: 1 - .4 * p, child: child)),
        );
      },
    );
  }
}
