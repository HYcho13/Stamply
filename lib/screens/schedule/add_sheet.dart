import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../state/trip_store.dart';
import '../../widgets/place_field.dart';
import '../../widgets/glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/look.dart';
import '../../widgets/place_picker.dart';
import '../../widgets/pickers.dart';

/// + 버튼에서 펼쳐지는 일정 추가 시트. 엽서 칸은 없다.
/// 새 날짜는 시트 안에서만 임시로 보이고, 일정을 실제로 추가해야 날짜 탭에 생긴다.
Future<TripItem?> showAddSheet(BuildContext context, {required String day}) {
  final look = TripLook.of(context);
  return showModalBottomSheet<TripItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .06),
    builder: (_) => TripScope(store: TripScope.read(context), child: TripLook(theme: look.theme, appDark: look.appDark, child: _AddSheet(day: day))),
  );
}

class _AddSheet extends StatefulWidget {
  const _AddSheet({required this.day});
  final String day;
  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _text = TextEditingController();
  final _place = TextEditingController();
  Place? _placeInfo;
  late String _day = widget.day;
  String _time = '';
  final Set<String> _pending = {};

  @override
  void initState() {
    super.initState();
    _place.addListener(() => setState(() {}));
  }

  String _mmdd(String d) => '${d.substring(5, 7)}/${d.substring(8, 10)}';

  @override
  Widget build(BuildContext context) {
    final store = TripScope.read(context);
    final look = TripLook.of(context);
    final chips = {...store.days, ..._pending, _day}.toList()..sort();
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, MediaQuery.viewInsetsOf(context).bottom + 18),
      child: Glass(
        radius: 28,
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('새 일정', 'New plan'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: TripLook.ink2)),
          const SizedBox(height: 10),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 2,
            maxLines: null,
            style: const TextStyle(fontSize: 19, height: 1.45, color: TripLook.ink),
            decoration: InputDecoration.collapsed(hintText: tr('무엇을 할까요?', 'What’s the plan?')),
          ),
          const SizedBox(height: 14),
          // 시안의 .chips: 높이 30, 둥글기 15, 고른 날은 진한 바탕
          SizedBox(
            height: 30,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final d in chips)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => setState(() => _day = d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: d == _day ? look.theme.accentOrDefault.withValues(alpha: .85) : Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(15)),
                      child: Text(_mmdd(d), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: d == _day ? look.theme.onAccent : TripLook.ink, fontFeatures: const [FontFeature.tabularFigures()])),
                    ),
                  ),
                ),
              Tooltip(
                message: tr('새 날짜 추가', 'Add a day'),
                child: GestureDetector(
                onTap: () async {
                  final v = await showGlassCalendar(context, _day, store.days.toSet());
                  if (v == null) return;
                  setState(() {
                    if (!store.days.contains(v)) _pending.add(v);
                    _day = v;
                  });
                },
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), shape: BoxShape.circle),
                  child: const Center(child: LineIcon(LineIcons.plus, size: 16, strokeWidth: 2.2, color: TripLook.ink)),
                ),
              ),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withValues(alpha: .06), width: .5),
            ),
            child: Column(children: [
              Row(children: [
                SizedBox(width: 44, child: Text(tr('시간', 'Time'), style: const TextStyle(fontSize: 15, color: TripLook.ink2))),
                const Spacer(),
                SizedBox(
                  height: 50,
                  child: Center(
                    child: GestureDetector(
                      onTap: () async {
                        final v = await showTimeWheel(context, _time);
                        if (v != null) setState(() => _time = v);
                      },
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(16)),
                        child: Text(_time.isEmpty ? tr('없음', 'None') : _time, style: TextStyle(fontSize: 15, color: _time.isEmpty ? TripLook.ink2 : TripLook.ink, fontFeatures: const [FontFeature.tabularFigures()])),
                      ),
                    ),
                  ),
                ),
              ]),
              Container(height: .5, color: Colors.black.withValues(alpha: .09)),
              Row(children: [
                SizedBox(width: 44, child: Text(tr('장소', 'Place'), style: const TextStyle(fontSize: 15, color: TripLook.ink2))),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    child: PlaceField(controller: _place, place: _placeInfo, near: store.nearPlace(_day), onPlace: (p) => setState(() => _placeInfo = p), style: const TextStyle(fontSize: 16, color: TripLook.ink)),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    final p = await pickPlaceFromMap(context, name: _place.text.trim(), place: _placeInfo, near: store.nearPlace(_day));
                    if (p == null || !mounted) return;
                    _place.text = p.name;
                    setState(() => _placeInfo = p);
                  },
                  child: Opacity(
                    opacity: 1, // 비어 있어도 지도에서 바로 고를 수 있다
                    child: Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(15)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        LineIcon(LineIcons.pin, size: 11, color: TripLook.ink),
                        SizedBox(width: 4),
                        Text(tr('지도', 'Map'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: TripLook.ink)),
                      ]),
                    ),
                  ),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: _btn(tr('취소', 'Cancel'), Colors.black.withValues(alpha: .06), TripLook.ink, () => Navigator.pop(context))),
            const SizedBox(width: 10),
            Expanded(
              child: _btn(tr('추가', 'Add'), TripLook.ink.withValues(alpha: .88), Colors.white, () {
                final text = _text.text.trim();
                if (text.isEmpty) return;
                final item = TripItem(id: newId('i'), tripId: store.trip.id, day: _day, time: _time, text: text, place: _place.text.trim(), placeInfo: _placeInfo);
                store.add(item);
                Navigator.pop(context, item);
              }),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _btn(String label, Color bg, Color fg, VoidCallback onTap) => SizedBox(
        height: 48,
        child: TextButton(
          style: TextButton.styleFrom(backgroundColor: bg, foregroundColor: fg, shape: const StadiumBorder()),
          onPressed: onTap,
          child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );
}
