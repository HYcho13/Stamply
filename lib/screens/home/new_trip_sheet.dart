import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/index_letters.dart';

import '../../services/cities.dart';
import '../../services/world.dart';
import '../../state/app_settings.dart';
import '../../widgets/glass.dart';
import '../../widgets/index_scrubber.dart';

/// 새 여행 시트: 여행 이름, 목적지(나라는 하나 이상 꼭 골라야 한다, 도시는 고르지 않아도 된다).
/// 한 여정에서 여러 나라를 가면 나라 칸을 여러 개 채운다. 나라를 고르면 그 아래에 빈 나라 칸이 하나 더 생긴다.
/// 나라 목록은 스크롤하면 오른쪽에 ㄱㄴㄷ(영어 화면은 A–Z) 색인이 나타난다.
/// 이름이나 나라 없이 만들기를 누르면 작은 반투명 알림이 잠깐 뜬다.
/// 나라 칸은 고른 나라를 칸 안에 그대로 보여주고, 누르면 목록이 열려 바꾸거나 적어서 찾을 수 있다.
/// 주요 도시가 있는 나라면 도시 칸이 하나 더 열리고, 도시를 고르면 도시 칸은 접히고 나라 칸에 '이탈리아 / 밀라노'로 올라간다.
Future<({String title, List<Destination> destinations})?> showNewTripSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .18),
      builder: (_) => const _NewTripSheet(),
    );

/// 목적지 바꾸기: 새 여행 시트의 나라·도시 칸만 쓴다. 지금 목적지가 골라진 채로 열린다.
Future<List<Destination>?> showDestinationSheet(BuildContext context, List<Destination> destinations) async {
  final r = await showModalBottomSheet<({String title, List<Destination> destinations})>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .18),
    builder: (_) => _NewTripSheet(destinationOnly: true, destinations: destinations),
  );
  return r?.destinations;
}

enum _Open { none, country, city }

class _NewTripSheet extends StatefulWidget {
  const _NewTripSheet({this.destinationOnly = false, this.destinations = const []});

  /// 이름 칸 없이 나라·도시만 고친다(폴더 메뉴의 '목적지 바꾸기')
  final bool destinationOnly;
  final List<Destination> destinations;
  @override
  State<_NewTripSheet> createState() => _NewTripSheetState();
}

/// 목적지 칸 하나(나라 찾기 칸 + 도시 칸)
class _Dest {
  _Dest([this.country, this.city]);
  String? country;
  String? city;
  final q = TextEditingController();
  final focus = FocusNode();
  final key = GlobalKey();

  /// 나라 칸에 보이는 글자: '이탈리아' 또는 도시를 골랐으면 '이탈리아 / 밀라노'
  String get label {
    final c = country;
    if (c == null) return '';
    final n = World.instance.name(c);
    final city = Cities.name(this.city);
    return city == null ? n : '$n / $city';
  }

  void dispose() {
    q.dispose();
    focus.dispose();
  }
}

class _NewTripSheetState extends State<_NewTripSheet> {
  final _name = TextEditingController();
  final _rows = <_Dest>[];
  // 열린 목록이 있는 칸과 목록 종류
  int _active = 0;
  _Open _open = _Open.none;
  // 나라 칸을 연 뒤 적은 글자. 비어 있으면 전체 목록(칸에 나라 이름이 있어도 거르지 않는다)
  String _filter = '';
  // 잠깐 떴다 사라지는 알림(나라를 고르지 않았을 때 등)
  String? _toast;
  bool _toastOn = false;
  Timer? _toastTimer;

  void _notice(String msg) {
    _toastTimer?.cancel();
    setState(() => (_toast = msg, _toastOn = true));
    _toastTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _toastOn = false);
    });
  }

  @override
  void initState() {
    super.initState();
    for (final d in widget.destinations) {
      _addRow(d.country, d.city);
    }
    _syncRows();
  }

  _Dest _addRow([String? country, String? city]) {
    final r = _Dest(country, city);
    r.q.text = r.label;
    r.focus.addListener(() {
      final i = _rows.indexOf(r);
      if (i < 0) return;
      if (r.focus.hasFocus) {
        // 칸을 누르면 목록을 열고, 적으면 고른 이름이 지워지도록 전체 선택
        r.q.selection = TextSelection(baseOffset: 0, extentOffset: r.q.text.length);
        setState(() {
          _filter = '';
          _active = i;
          _open = _Open.country;
        });
        _reveal(r);
      } else {
        // 고르지 않고 나가면 칸을 고른 나라 이름으로 되돌린다
        r.q.text = r.label;
        if (_active == i && _open == _Open.country) setState(() => _open = _Open.none);
      }
    });
    _rows.add(r);
    return r;
  }

  /// 마지막 칸에 나라가 골라져 있고 도시 목록이 열려 있지 않으면 빈 나라 칸을 하나 더 둔다.
  /// 비어 있는 칸은 맨 끝 하나만 남긴다.
  void _syncRows() {
    for (var i = _rows.length - 2; i >= 0; i--) {
      if (_rows[i].country == null && !_rows[i].focus.hasFocus) {
        _rows.removeAt(i).dispose();
        if (_active > i) _active--;
      }
    }
    if (_rows.isEmpty) {
      _addRow();
      return;
    }
    final last = _rows.length - 1;
    if (_rows[last].country != null && !(_active == last && _open == _Open.city)) _addRow();
  }

  @override
  void dispose() {
    _name.dispose();
    for (final r in _rows) {
      r.dispose();
    }
    _toastTimer?.cancel();
    super.dispose();
  }

  /// 목록을 연 칸이 시트 위쪽에 오도록 스크롤한다(나라가 많을 때 목록이 단추 위에서 잘리지 않게).
  /// 목록이 펼쳐지는 애니메이션(260ms)과 키보드가 올라온 뒤에 맞춘다.
  /// 맨 아래 칸은 키보드가 올라오며 시트 높이가 한 번 더 바뀌므로, 키보드가 다 올라온 뒤에 한 번 더 맞춘다.
  void _reveal(_Dest r) {
    for (final ms in const [320, 700]) {
      Future.delayed(Duration(milliseconds: ms), () {
        final ctx = r.key.currentContext;
        if (!mounted || ctx == null || !ctx.mounted || _rows.indexOf(r) != _active || _open == _Open.none) return;
        Scrollable.ensureVisible(ctx, alignment: 0, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
      });
    }
  }

  void _pickCountry(int i, String code) {
    final r = _rows[i];
    setState(() {
      if (code != r.country) r.city = null;
      r.country = code;
      _active = i;
      _open = Cities.of(code).isEmpty ? _Open.none : _Open.city;
      r.q.text = r.label;
      _syncRows();
    });
    if (_open == _Open.city) _reveal(r);
    // 도시가 있으면 도시 목록이 이어서 열린다(포커스 해제 리스너는 나라 목록일 때만 닫는다)
    FocusScope.of(context).unfocus();
  }

  void _pickCity(int i, String? key) {
    final r = _rows[i];
    setState(() {
      r.city = key;
      r.q.text = r.label;
      _open = _Open.none;
      _syncRows();
    });
  }

  void _toggleCity(int i) {
    FocusScope.of(context).unfocus();
    setState(() {
      final opening = !(_active == i && _open == _Open.city);
      _active = i;
      _open = opening ? _Open.city : _Open.none;
      _syncRows();
    });
    if (_open == _Open.city) _reveal(_rows[i]);
  }

  void _remove(int i) {
    FocusScope.of(context).unfocus();
    setState(() {
      _rows.removeAt(i).dispose();
      _open = _Open.none;
      _active = 0;
      _syncRows();
    });
  }

  List<Destination> get _destinations {
    final out = <Destination>[];
    for (final r in _rows) {
      final c = r.country;
      if (c == null) continue;
      final d = Destination(c, r.city);
      if (!out.contains(d)) out.add(d);
    }
    return out;
  }

  void _make() {
    final name = _name.text.trim();
    if (name.isEmpty && !widget.destinationOnly) {
      _notice(tr('여행 이름을 적어주세요', 'Name your trip'));
      return;
    }
    final dests = _destinations;
    if (dests.isEmpty) {
      _notice(tr('나라를 선택하세요', 'Choose a country'));
      return;
    }
    Navigator.pop(context, (title: name, destinations: dests));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final fill = c.dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .7);
    InputDecoration deco(String hint) => InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: c.ink3),
          filled: true,
          fillColor: fill,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        );
    Widget chevron(bool open, VoidCallback onTap, String tip) => IconButton(
          tooltip: tip,
          icon: AnimatedRotation(turns: open ? .5 : 0, duration: const Duration(milliseconds: 200), child: Icon(Icons.keyboard_arrow_down_rounded, color: c.ink2)),
          onPressed: onTap,
        );
    Widget row({Widget? lead, required String label, bool selected = false, required VoidCallback onTap}) => InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: selected ? BoxDecoration(color: c.ink.withValues(alpha: .06), borderRadius: BorderRadius.circular(10)) : null,
            child: Row(children: [
              if (lead != null) ...[lead, const SizedBox(width: 10)],
              Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: c.ink, fontWeight: selected ? FontWeight.w600 : FontWeight.w400))),
              if (selected) Icon(Icons.check_rounded, size: 18, color: c.ink2),
            ]),
          ),
        );
    Widget dropdown(bool open, Widget Function() body) => AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !open
              ? const SizedBox(width: double.infinity)
              : Container(
                  margin: const EdgeInsets.only(top: 6),
                  constraints: const BoxConstraints(maxHeight: 230),
                  decoration: BoxDecoration(color: c.dark ? Colors.white.withValues(alpha: .06) : Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(14)),
                  child: body(),
                ),
        );

    final all = World.instance.search(_filter);
    final filled = _rows.where((r) => r.country != null).length;
    final lastFilled = _rows.lastIndexWhere((r) => r.country != null);

    // 목적지 칸 하나: 나라 칸(+ 나라 목록), 도시 칸(+ 도시 목록)
    Widget dest(int i) {
      final r = _rows[i];
      final cities = Cities.of(r.country);
      // 다른 칸에서 이미 고른 나라는 목록에서 뺀다
      final taken = {for (final o in _rows) if (o != r && o.country != null) o.country};
      final list = taken.isEmpty ? all : [for (final e in all) if (!taken.contains(e.$1)) e];
      final countryOpen = _active == i && _open == _Open.country;
      final cityOpen = _active == i && _open == _Open.city;
      // 도시를 고르면 나라 칸으로 올라가므로 도시 칸은 도시를 고르기 전이나 목록을 열었을 때만 보인다
      // 도시를 안 고른 나라가 여럿이어도 도시 칸은 마지막으로 고른 나라에만 둬서 시트가 길어지지 않게 한다
      // (다른 나라는 나라 칸에서 같은 나라를 다시 고르면 도시 목록이 열린다)
      final showCity = cities.isNotEmpty && (cityOpen || (r.city == null && i == lastFilled));
      final hint = r.country != null ? tr('나라 이름으로 찾기', 'Search countries') : (filled == 0 ? tr('나라 선택', 'Choose a country') : tr('나라 추가', 'Add a country'));
      return Padding(
        key: r.key,
        padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // 나라: 고른 나라가 칸 안에 국기와 함께 보인다
          TextField(
            controller: r.q,
            focusNode: r.focus,
            style: TextStyle(color: c.ink, fontSize: 16, fontWeight: r.country != null ? FontWeight.w500 : FontWeight.w400),
            decoration: deco(hint).copyWith(
              prefixIcon: r.country == null ? null : Padding(padding: const EdgeInsets.only(left: 14, right: 10), child: FlagImage(r.country, height: 15)),
              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                if (r.country != null && filled > 1)
                  IconButton(
                    tooltip: tr('이 나라 빼기', 'Remove this country'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: c.ink2),
                    onPressed: () => _remove(i),
                  ),
                chevron(countryOpen, () {
                  if (countryOpen) {
                    r.focus.unfocus();
                  } else {
                    r.focus.requestFocus();
                  }
                }, tr('나라 목록 열기', 'Show countries')),
              ]),
            ),
            onChanged: (v) => setState(() {
              _filter = v;
              _active = i;
              _open = _Open.country;
            }),
          ),
          dropdown(
            countryOpen,
            () => list.isEmpty
                ? Padding(padding: const EdgeInsets.all(16), child: Text(tr('찾는 나라가 없어요', 'No matching country'), style: TextStyle(color: c.ink2)))
                : IndexedList(
                    // 고른 나라가 있으면 그 나라 근처에서 열린다(적어서 찾는 중이면 맨 위)
                    initialIndex: _filter.isEmpty ? list.indexWhere((e) => e.$1 == r.country).clamp(0, list.length) : 0,
                    labels: [for (final (_, n) in list) n],
                    letters: L10n.en ? IndexLetters.latin : IndexLetters.hangul,
                    itemExtent: 40,
                    itemBuilder: (_, k) {
                      final (code, name) = list[k];
                      return row(lead: FlagImage(code, height: 15), label: name, selected: code == r.country, onTap: () => _pickCountry(i, code));
                    },
                  ),
          ),
          // 도시: 주요 도시가 있는 나라만. 고르지 않아도 된다
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !showCity
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      GestureDetector(
                        onTap: () => _toggleCity(i),
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.only(left: 14),
                          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(14)),
                          child: Row(children: [
                            Expanded(
                              child: Text(
                                Cities.name(r.city) ?? tr('도시 선택', 'Choose a city'),
                                style: TextStyle(fontSize: 16, color: r.city == null ? c.ink3 : c.ink, fontWeight: r.city == null ? FontWeight.w400 : FontWeight.w500),
                              ),
                            ),
                            chevron(cityOpen, () => _toggleCity(i), tr('도시 목록 열기', 'Show cities')),
                          ]),
                        ),
                      ),
                      dropdown(
                        cityOpen,
                        () => ListView(
                          padding: const EdgeInsets.all(4),
                          shrinkWrap: true,
                          children: [
                            row(label: tr('선택 안 함', 'None'), selected: r.city == null, onTap: () => _pickCity(i, null)),
                            for (final (key, name) in cities) row(label: name, selected: key == r.city, onTap: () => _pickCity(i, key)),
                          ],
                        ),
                      ),
                    ]),
                  ),
          ),
        ]),
      );
    }

    return Padding(
      // 위로는 상태바 아래까지만 커진다(키보드가 올라와도 제목이 가려지지 않게)
      padding: EdgeInsets.fromLTRB(14, MediaQuery.viewPaddingOf(context).top + 12, 14, inset + 18),
      child: _withToast(Glass(
        radius: 28,
        opacity: c.dark ? .55 : .7,
        tint: c.glassTint,
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(widget.destinationOnly ? tr('목적지 바꾸기', 'Change destination') : tr('새 여행', 'New trip'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.ink2)),
          const SizedBox(height: 10),
          if (!widget.destinationOnly) ...[
            TextField(
              controller: _name,
              autofocus: true,
              style: TextStyle(color: c.ink, fontSize: 16),
              decoration: deco(tr('여행 이름', 'Trip name')),
              onTap: () => setState(() => _open = _Open.none),
            ),
            const SizedBox(height: 8),
          ],
          // 나라 칸이 많아지면 칸들만 스크롤된다
          Flexible(
            child: SingleChildScrollView(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (var i = 0; i < _rows.length; i++) dest(i)]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Btn(label: tr('취소', 'Cancel'), onTap: () => Navigator.pop(context))),
            const SizedBox(width: 10),
            Expanded(child: _Btn(label: widget.destinationOnly ? tr('저장', 'Save') : tr('만들기', 'Create'), primary: true, onTap: _make)),
          ]),
        ]),
      )),
    );
  }

  /// 시트 가운데 위에 잠깐 뜨는 작고 반투명한 알림(누르기는 그대로 시트로 간다)
  Widget _withToast(Widget sheet) {
    final c = AppColors.of(context);
    return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
      sheet,
      Positioned(
        top: 0,
        bottom: 0,
        child: IgnorePointer(
          child: Center(
            child: AnimatedOpacity(
              opacity: _toastOn ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedScale(
                scale: _toastOn ? 1 : .92,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: Glass(
                  radius: 18,
                  opacity: c.dark ? .5 : .55,
                  tint: c.dark ? const Color(0xFF2A2A30) : const Color(0xFF1D1D1F),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Text(_toast ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _Btn extends StatelessWidget {
  const _Btn({required this.label, required this.onTap, this.primary = false});
  final String label;
  final VoidCallback onTap;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: primary ? (c.dark ? Colors.white : const Color(0xFF1D1D1F).withValues(alpha: .88)) : (c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .06)),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: primary ? (c.dark ? const Color(0xFF111114) : Colors.white) : c.ink)),
      ),
    );
  }
}
