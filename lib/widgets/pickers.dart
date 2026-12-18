
import 'package:flutter/material.dart';

import 'liquid_glass.dart';
import 'look.dart';
import 'motion.dart';

import '../l10n/lang.dart';

/// 유리 팝오버 안의 시·분 휠. 분은 5분 단위. 지우면 '' 반환, 닫으면 null.
Future<String?> showTimeWheel(BuildContext context, String initial) {
  final look = TripLook.of(context);
  var h = 12, m = 0;
  if (initial.isNotEmpty) {
    h = int.parse(initial.substring(0, 2));
    m = (int.parse(initial.substring(3, 5)) / 5).round().clamp(0, 11);
  } else {
    m = 0;
  }
  final hc = FixedExtentScrollController(initialItem: h);
  final mc = FixedExtentScrollController(initialItem: m);
  String two(int v) => v.toString().padLeft(2, '0');
  return showGeneralDialog<String>(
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
            dark: false,
            tintOpacity: .76,
            reactive: false,
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                TextButton(onPressed: () => Navigator.pop(c, ''), child: Text(tr('지우기', 'Clear'), style: const TextStyle(color: TripLook.ink2))),
                const Spacer(),
                Text(tr('시간', 'Time'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(c, '${two(hc.selectedItem % 24)}:${two((mc.selectedItem % 12) * 5)}'),
                  child: Text(tr('완료', 'Done'), style: TextStyle(color: look.accent == const Color(0xFF1D1D1F) ? TripLook.ink : look.accent, fontWeight: FontWeight.w700)),
                ),
              ]),
              SizedBox(
                height: 180,
                child: Stack(alignment: Alignment.center, children: [
                  Container(height: 36, margin: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: Colors.black.withValues(alpha: .055), borderRadius: BorderRadius.circular(11))),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _wheel(hc, 24, (i) => two(i)),
                    const Text(':', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                    _wheel(mc, 12, (i) => two(i * 5)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ),
  );
}

Widget _wheel(FixedExtentScrollController c, int n, String Function(int) label) => SizedBox(
      width: 76,
      child: ListWheelScrollView.useDelegate(
        controller: c,
        itemExtent: 36,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 1.6,
        overAndUnderCenterOpacity: .35,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: n,
          builder: (_, i) => Center(child: Text(label(i), style: const TextStyle(fontSize: 22, fontFeatures: [FontFeature.tabularFigures()]))),
        ),
      ),
    );

/// 유리 팝오버 안의 작은 달력. 일정이 있는 날은 점으로 표시.
Future<String?> showGlassCalendar(BuildContext context, String initial, Set<String> marked) {
  final look = TripLook.of(context);
  final init = initial.isEmpty ? DateTime.now() : DateTime.parse(initial);
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('닫기', 'Close'),
    barrierColor: Colors.black.withValues(alpha: .08),
    transitionDuration: Motion.duration(const Duration(milliseconds: 260)),
    transitionBuilder: (c, a, _, child) => Motion.transition(a, child, () => FadeTransition(opacity: a, child: child)),
    pageBuilder: (c, _, __) => Center(
      child: SizedBox(
        width: 300,
        child: Material(
          type: MaterialType.transparency,
          child: LiquidGlassContainer(
            radius: 26,
            dark: false,
            tintOpacity: .76,
            reactive: false,
            padding: const EdgeInsets.all(12),
            child: _Calendar(init: init, marked: marked, accent: look.accent, onAccent: look.onAccent, onPick: (d) => Navigator.pop(c, d)),
          ),
        ),
      ),
    ),
  );
}

class _Calendar extends StatefulWidget {
  const _Calendar({required this.init, required this.marked, required this.accent, required this.onAccent, required this.onPick});
  final DateTime init;
  final Set<String> marked;
  final Color accent, onAccent;
  final ValueChanged<String> onPick;
  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late DateTime month = DateTime(widget.init.year, widget.init.month);
  String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final n = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday % 7; // 일요일 시작
    final sel = key(widget.init), today = key(DateTime.now());
    final wd = L10n.en ? const ['S', 'M', 'T', 'W', 'T', 'F', 'S'] : const ['일', '월', '화', '수', '목', '금', '토'];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        IconButton(onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)), icon: const Icon(Icons.chevron_left)),
        Expanded(child: Text(monthLabel(month.year, month.month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
        IconButton(onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)), icon: const Icon(Icons.chevron_right)),
      ]),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final w in wd) Center(child: Text(w, style: const TextStyle(fontSize: 11, color: TripLook.ink2))),
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var d = 1; d <= n; d++)
            Builder(builder: (_) {
              final k = key(DateTime(month.year, month.month, d));
              final on = k == sel;
              return InkResponse(
                onTap: () => widget.onPick(k),
                child: Container(
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: on ? widget.accent : null),
                  child: Stack(alignment: Alignment.center, children: [
                    Text('$d', style: TextStyle(fontSize: 14, fontWeight: k == today ? FontWeight.w800 : FontWeight.w400, color: on ? widget.onAccent : TripLook.ink, fontFeatures: const [FontFeature.tabularFigures()])),
                    if (widget.marked.contains(k))
                      Positioned(bottom: 4, child: Container(width: 3, height: 3, decoration: BoxDecoration(shape: BoxShape.circle, color: on ? widget.onAccent : TripLook.ink))),
                  ]),
                ),
              );
            }),
        ],
      ),
    ]);
  }
}

/// 날짜 범위 고르기: 첫 탭은 시작일, 다음 탭은 끝날. 시작일보다 앞을 누르거나 범위가 이미 있으면 새로 시작.
({String? start, String? end}) pickRange(String? start, String? end, String tapped) {
  if (start == null || end != null || tapped.compareTo(start) < 0) return (start: tapped, end: null);
  return (start: start, end: tapped);
}

/// 시트 안에 바로 놓는 범위 달력. [start]~[end]를 포인트 색으로 잇는다.
class RangeCalendar extends StatefulWidget {
  const RangeCalendar({super.key, this.start, this.end, required this.accent, required this.onAccent, required this.onChanged});
  final String? start, end;
  final Color accent, onAccent;
  final void Function(String? start, String? end) onChanged;
  @override
  State<RangeCalendar> createState() => _RangeCalendarState();
}

class _RangeCalendarState extends State<RangeCalendar> {
  late DateTime month = () {
    final d = widget.start == null ? DateTime.now() : DateTime.parse(widget.start!);
    return DateTime(d.year, d.month);
  }();
  String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month, 1);
    final n = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday % 7; // 일요일 시작
    final today = key(DateTime.now());
    final s = widget.start, e = widget.end;
    final wd = L10n.en ? const ['S', 'M', 'T', 'W', 'T', 'F', 'S'] : const ['일', '월', '화', '수', '목', '금', '토'];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        IconButton(tooltip: tr('이전 달', 'Previous month'), onPressed: () => setState(() => month = DateTime(month.year, month.month - 1)), icon: const Icon(Icons.chevron_left)),
        Expanded(child: Text(monthLabel(month.year, month.month), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
        IconButton(tooltip: tr('다음 달', 'Next month'), onPressed: () => setState(() => month = DateTime(month.year, month.month + 1)), icon: const Icon(Icons.chevron_right)),
      ]),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        childAspectRatio: 1.15,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final w in wd) Center(child: Text(w, style: const TextStyle(fontSize: 11, color: TripLook.ink2))),
          for (var i = 0; i < lead; i++) const SizedBox(),
          for (var d = 1; d <= n; d++)
            Builder(builder: (_) {
              final k = key(DateTime(month.year, month.month, d));
              final edge = k == s || k == e;
              final inside = s != null && e != null && k.compareTo(s) > 0 && k.compareTo(e) < 0;
              // 범위 띠: 시작일은 오른쪽 반, 끝날은 왼쪽 반, 사이는 가득
              final band = s != null && e != null && e != s && (inside || edge);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final r = pickRange(s, e, k);
                  widget.onChanged(r.start, r.end);
                },
                child: Stack(alignment: Alignment.center, children: [
                  if (band)
                    Positioned.fill(
                      top: 5,
                      bottom: 5,
                      child: FractionallySizedBox(
                        alignment: k == s ? Alignment.centerRight : Alignment.centerLeft,
                        widthFactor: k == s || k == e ? .5 : 1,
                        child: ColoredBox(color: widget.accent.withValues(alpha: .14)),
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.all(4),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: edge ? widget.accent : null),
                    alignment: Alignment.center,
                    child: Text('$d',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: k == today ? FontWeight.w800 : FontWeight.w400,
                          color: edge ? widget.onAccent : TripLook.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        )),
                  ),
                ]),
              );
            }),
        ],
      ),
    ]);
  }
}
