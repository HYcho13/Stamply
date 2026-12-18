import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import '../models/models.dart';
import '../services/mapbox_search.dart';
import '../services/places.dart';
import 'glass.dart';
import 'look.dart';

/// 장소 입력 칸. 적는 동안 Google Places 자동완성 후보가 유리 목록으로 뜨고,
/// 고르면 이름·좌표·국가 코드를 [onPlace]로 알린다. 고른 뒤 글자를 고치면 null을 알린다.
/// API 키가 없으면 평범한 입력 칸(직접 적기)으로 동작한다.
class PlaceField extends StatefulWidget {
  const PlaceField({
    super.key,
    required this.controller,
    required this.place,
    required this.onPlace,
    this.style,
    this.textAlign = TextAlign.right,
    this.client,
    this.near,
  });

  final TextEditingController controller;
  final Place? place;
  final ValueChanged<Place?> onPlace;
  final TextStyle? style;
  final TextAlign textAlign;
  final PlaceSearch? client;

  /// 이 근처 결과를 먼저 보여준다(같은 여행의 다른 장소)
  final Place? near;

  @override
  State<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends State<PlaceField> {
  late final PlaceSearch _client = widget.client ?? defaultPlaceSearch();
  final _link = LayerLink();
  final _portal = OverlayPortalController();
  final _focus = FocusNode();
  Timer? _debounce;
  List<PlaceSuggestion> _items = const [];
  bool _loading = false;
  bool _failed = false;
  bool _above = false;
  double _dx = 14; // 목록 오른쪽 끝을 화면 오른쪽 여백(20)에 맞추기 위한 이동
  int _query = 0; // 늦게 온 응답이 새 결과를 덮지 않게
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    _lastText = widget.controller.text;
    widget.controller.addListener(_onText);
    _focus.addListener(() {
      if (!_focus.hasFocus) _hide(endSession: true);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onText);
    _focus.dispose();
    super.dispose();
  }

  void _onText() {
    final t = widget.controller.text;
    if (t == _lastText) return; // 커서만 움직인 경우
    _lastText = t;
    if (widget.place != null && t.trim() != widget.place!.name) widget.onPlace(null);
    if (!_client.enabled || !_focus.hasFocus) return;
    _debounce?.cancel();
    if (t.trim().isEmpty) return _hide();
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(t));
  }

  Future<void> _search(String q) async {
    final id = ++_query;
    setState(() {
      _loading = true;
      _failed = false;
    });
    _show();
    try {
      final r = await _client.autocomplete(q, near: widget.place ?? widget.near);
      if (!mounted || id != _query) return;
      setState(() {
        _items = r.take(5).toList();
        _loading = false;
      });
    } catch (e) {
      debugPrint('장소 자동완성 실패: $e');
      if (!mounted || id != _query) return;
      setState(() {
        _items = const [];
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _pick(PlaceSuggestion s) async {
    final id = ++_query;
    setState(() => _loading = true);
    try {
      final p = await _client.details(s.placeId);
      if (!mounted || id != _query) return;
      final name = p.name.isEmpty ? s.mainText : p.name;
      final place = name == p.name ? p : Place(name: name, placeId: p.placeId, lat: p.lat, lng: p.lng, countryCode: p.countryCode, address: p.address);
      _lastText = name;
      widget.controller.value = TextEditingValue(text: name, selection: TextSelection.collapsed(offset: name.length));
      widget.onPlace(place);
      _hide();
      _focus.unfocus();
    } catch (e) {
      debugPrint('장소 상세 실패: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show() {
    // 아래 공간이 모자라면(키보드가 올라온 시트 등) 칸 위에 띄운다
    // Scaffold 안에서는 키보드 높이가 MediaQuery에서 빠지므로 창(View) 기준 값을 쓴다
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final view = MediaQueryData.fromView(View.of(context));
      final topLeft = box.localToGlobal(Offset.zero);
      final bottom = topLeft.dy + box.size.height;
      _above = view.size.height - view.viewInsets.bottom - bottom < 260;
      _dx = (view.size.width - 20) - (topLeft.dx + box.size.width);
    }
    _portal.show();
  }

  void _hide({bool endSession = false}) {
    _debounce?.cancel();
    if (endSession) _client.endSession();
    if (_portal.isShowing) _portal.hide();
    if (mounted) setState(() => _items = const []);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: _portal,
        overlayChildBuilder: _list,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          // 후보 목록을 눌러도 입력 칸 밖을 누른 것으로 치지 않게 같은 묶음으로 둔다
          groupId: this,
          textAlign: widget.textAlign,
          style: widget.style,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration.collapsed(hintText: _client.enabled ? tr('장소 검색', 'Search places') : tr('장소', 'Place')),
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    final width = (MediaQueryData.fromView(View.of(context)).size.width - 40).clamp(240.0, 420.0);
    return Positioned(
      width: width,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        // 화면 양옆 여백 20 안에 펼치고, 칸을 감싼 상자의 안쪽 여백(14)만큼 위나 아래로 띄운다
        targetAnchor: _above ? Alignment.topRight : Alignment.bottomRight,
        followerAnchor: _above ? Alignment.bottomRight : Alignment.topRight,
        offset: Offset(_dx, _above ? -14 : 14),
        child: TapRegion(
          groupId: this,
          onTapOutside: (_) => _hide(endSession: true),
          child: Material(
            type: MaterialType.transparency,
            child: Glass(
              radius: 18,
              opacity: .86,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_loading && _items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: TripLook.ink2))),
                  )
                else if (_items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Text(_failed ? tr('지금은 검색이 안 돼요. 장소를 직접 적어도 괜찮아요', 'Search isn’t available right now. You can type the place yourself') : tr('찾는 장소가 없어요', 'No places found'),
                        style: const TextStyle(fontSize: 14, color: TripLook.ink2)),
                  )
                else
                  for (final s in _items) _row(s),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(_client.attribution, textAlign: TextAlign.right, style: const TextStyle(fontSize: 10.5, color: TripLook.ink3)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(PlaceSuggestion s) => InkWell(
        onTap: _loading ? null : () => _pick(s),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(children: [
            const Icon(Icons.place_outlined, size: 18, color: TripLook.ink2),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.mainText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: TripLook.ink)),
                if (s.secondaryText.isNotEmpty)
                  Text(s.secondaryText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: TripLook.ink2)),
              ]),
            ),
          ]),
        ),
      );
}
