import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../l10n/lang.dart';
import '../models/models.dart';
import '../services/geocode.dart';
import '../services/mapbox_search.dart';
import '../services/mapbox.dart';
import '../services/places.dart';
import 'line_icon.dart';
import 'look.dart';
import 'motion.dart';
import 'place_field.dart';
import 'place_map.dart';

/// 지도 버튼: 앱 안 지도(Mapbox)가 있으면 지도에서 장소를 고르는 창을 열어 고른 장소를 돌려준다.
/// 지도가 없으면 예전처럼 구글 지도에서 보여주기만 하고 null.
Future<Place?> pickPlaceFromMap(BuildContext context, {required String name, Place? place, Place? near}) async {
  if (!mapboxEnabled) {
    await showPlace(context, name: name, place: place);
    return null;
  }
  final look = TripLook.of(context);
  return Navigator.of(context).push<Place>(PageRouteBuilder<Place>(
    transitionDuration: Motion.duration(const Duration(milliseconds: 520)),
    reverseTransitionDuration: Motion.duration(const Duration(milliseconds: 380)),
    pageBuilder: (c, a, s) => look.wrap(PlacePickerPage(initial: place, near: near, query: name)),
    transitionsBuilder: (c, a, s, child) => Motion.transition(a, child, () {
      final t = CurvedAnimation(parent: a, curve: const Cubic(.32, .72, 0, 1), reverseCurve: Curves.easeInCubic);
      return SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(t), child: child);
    }),
  ));
}

/// 지도 확대 정도에 맞춘 주변 검색 반경(미터): 화면 가운데 핀 둘레 정도만 본다
double nearbyRadiusForZoom(double zoom) => (45 * math.pow(2, 17 - zoom)).clamp(25.0, 2000.0).toDouble();

/// 지도에서 장소 고르기: 지도를 움직이면 가운데 핀 아래의 장소를 찾고, 위 검색 칸으로 바로 찾아갈 수도 있다.
class PlacePickerPage extends StatefulWidget {
  const PlacePickerPage({super.key, this.initial, this.near, this.query = '', this.places, this.search, this.geocoder});
  final Place? initial;

  /// 처음 보여줄 근처(같은 여행의 다른 일정 장소). [initial]이 없을 때 쓴다.
  final Place? near;
  final String query;
  final PlacesClient? places;
  final PlaceSearch? search;
  final ReverseGeocoder? geocoder;

  @override
  State<PlacePickerPage> createState() => _PlacePickerPageState();
}

class _PlacePickerPageState extends State<PlacePickerPage> {
  late final PlacesClient _places = widget.places ?? PlacesClient();
  late final PlaceSearch _finder = widget.search ?? defaultPlaceSearch();
  late final ReverseGeocoder _geo = widget.geocoder ?? ReverseGeocoder();
  late final _search = TextEditingController(text: widget.initial == null ? widget.query : '');
  mb.MapboxMap? _map;
  bool _moving = false;
  bool _loading = false;
  int _query = 0;
  Timer? _debounce;

  /// 지금 핀 아래 후보들과 고른 것
  List<Place> _candidates = const [];
  Place? _picked;

  /// 후보를 눌러 그쪽으로 옮길 때는 다시 찾지 않는다
  bool _keep = false;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    if (p != null) {
      _candidates = [p];
      _picked = p;
      _keep = true;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  mb.CameraOptions get _startCam {
    final p = widget.initial ?? widget.near;
    if (p == null) return mb.CameraOptions(center: mb.Point(coordinates: mb.Position(127.0, 33.0)), zoom: 2.2);
    return mb.CameraOptions(center: mb.Point(coordinates: mb.Position(p.lng, p.lat)), zoom: widget.initial != null ? 12.5 : 11);
  }

  Future<void> _onMapCreated(mb.MapboxMap map) async {
    _map = map;
    await map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(mb.CompassSettings(enabled: false));
    // 지도를 누르면 그곳으로, 지도의 가게·명소 이름을 누르면 그 장소로 핀이 옮겨 간다
    map.addInteraction(mb.TapInteraction.onMap((ctx) => _moveTo(ctx.point)));
    map.addInteraction(mb.TapInteraction(mb.StandardPOIs(), (f, ctx) {
      _prefer = f.name;
      _moveTo(_pointOf(f.geometry) ?? ctx.point);
    }));
    if (!mounted) return;
    final lift = 190.0 + MediaQuery.paddingOf(context).bottom;
    await map.logo.updateSettings(mb.LogoSettings(marginBottom: lift, marginLeft: 12));
    await map.attribution.updateSettings(mb.AttributionSettings(marginBottom: lift, marginRight: 8));
    // 처음 연 곳이 이미 고른 장소가 아니면 바로 핀 아래를 찾는다
    if (widget.initial == null && widget.near != null) _lookup();
  }

  /// 지도에서 누른 이름(그 이름의 후보가 있으면 먼저 고른다)
  String? _prefer;

  void _moveTo(mb.Point p) => _map?.easeTo(mb.CameraOptions(center: p), mb.MapAnimationOptions(duration: Motion.reduce ? 0 : 450));

  static mb.Point? _pointOf(Map<String?, Object?> g) {
    final c = g['coordinates'];
    if (c is List && c.length >= 2 && c[0] is num && c[1] is num) return mb.Point(coordinates: mb.Position(c[0] as num, c[1] as num));
    return null;
  }

  void _onIdle() {
    if (_moving) setState(() => _moving = false);
    if (_keep) {
      _keep = false;
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _lookup);
  }

  Future<void> _lookup() async {
    final map = _map;
    if (map == null || !mounted) return;
    final cam = await map.getCameraState();
    final c = cam.center.coordinates;
    final lat = c.lat.toDouble(), lng = c.lng.toDouble();
    final id = ++_query;
    setState(() => _loading = true);
    final near = cam.zoom >= 13 && _places.enabled
        ? _places.nearby(lat, lng, radius: nearbyRadiusForZoom(cam.zoom)).catchError((Object e) {
            debugPrint('주변 장소 실패: $e');
            return const <Place>[];
          })
        : Future.value(const <Place>[]);
    final here = _geo.lookup(lat, lng).catchError((Object e) {
      debugPrint('역지오코딩 실패: $e');
      return null;
    });
    final results = await near;
    final spot = await here;
    if (!mounted || id != _query) return;
    final prefer = _prefer;
    _prefer = null;
    final list = <Place>[
      // 지도에서 누른 가게·명소 이름: 주변 검색에 없으면 그 이름 + 역지오코딩한 주소·나라로 후보를 만든다
      if (prefer != null && prefer.isNotEmpty && !results.any((r) => r.name == prefer))
        Place(name: prefer, placeId: '', lat: lat, lng: lng, countryCode: spot?.countryCode, address: spot?.address ?? ''),
      ...results.take(5),
      if (spot != null && !results.any((r) => r.name == spot.name)) spot,
    ];
    // 아무것도 못 찾으면(키가 없거나 바다 위) 좌표만 있는 "고른 위치"
    if (list.isEmpty) {
      final q = _search.text.trim();
      list.add(Place(name: q.isNotEmpty ? q : tr('지도에서 고른 곳', 'Pinned spot'), placeId: '', lat: lat, lng: lng));
    }
    setState(() {
      _loading = false;
      _candidates = list;
      _picked = list.firstWhere((p) => p.name == prefer, orElse: () => list.first);
    });
  }

  /// 후보를 고르면 핀이 그 장소로 미끄러져 간다
  Future<void> _choose(Place p, {double? zoom}) async {
    setState(() {
      _picked = p;
      if (!_candidates.contains(p)) _candidates = [p, ..._candidates];
    });
    final map = _map;
    if (map == null) return;
    _keep = true;
    await map.easeTo(
      mb.CameraOptions(center: mb.Point(coordinates: mb.Position(p.lng, p.lat)), zoom: zoom),
      mb.MapAnimationOptions(duration: Motion.reduce ? 0 : 650),
    );
  }

  void _searched(Place? p) {
    if (p == null) return;
    _query++; // 늦게 온 주변 검색이 고른 장소를 덮지 않게
    setState(() {
      _loading = false;
      _candidates = [p];
    });
    _choose(p, zoom: 13.5);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F5),
      resizeToAvoidBottomInset: false,
      body: Stack(children: [
        Positioned.fill(
          child: mb.MapWidget(
            key: const ValueKey('place-picker-map'),
            styleUri: mb.MapboxStyles.STANDARD,
            viewport: mb.CameraViewportState(center: _startCam.center, zoom: _startCam.zoom),
            onMapCreated: _onMapCreated,
            onCameraChangeListener: (_) {
              if (!_moving) setState(() => _moving = true);
            },
            onMapIdleListener: (_) => _onIdle(),
            gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
          ),
        ),
        // 가운데 핀: 끄는 동안 살짝 떠오르고, 놓으면 내려앉는다
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -_PinPainter.height / 2),
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  offset: Offset(0, _moving ? -.22 : 0),
                  child: const CustomPaint(size: Size(_PinPainter.width, _PinPainter.height), painter: _PinPainter()),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: _moving ? 8 : 12,
                height: _moving ? 3 : 4,
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: _moving ? .14 : .28), borderRadius: BorderRadius.circular(4)),
              ),
            ),
          ),
        ),
        // 위: 닫기 + 검색 칸 (지도 위 흐림은 플랫폼 뷰에 먹지 않아 거의 불투명한 유리로)
        Positioned(
          left: 16,
          right: 16,
          top: pad.top + 10,
          child: Row(children: [
            _Pill(
              width: 46,
              onTap: () => Navigator.pop(context),
              label: tr('닫기', 'Close'),
              child: const Center(child: LineIcon(LineIcons.close16, size: 16, color: TripLook.ink)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Pill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    const LineIcon(LineIcons.search, size: 16, color: TripLook.ink2),
                    const SizedBox(width: 8),
                    Expanded(
                      child: PlaceField(
                        controller: _search,
                        place: null,
                        onPlace: _searched,
                        client: _finder,
                        near: widget.initial ?? widget.near,
                        textAlign: TextAlign.left,
                        style: const TextStyle(fontSize: 16, color: TripLook.ink),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
        // 아래: 핀 아래 장소 카드
        Positioned(left: 12, right: 12, bottom: pad.bottom + 12, child: _card()),
      ]),
    );
  }

  Widget _card() {
    final p = _picked;
    final others = _candidates.where((c) => c != p).toList();
    return _Surface(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Row(
            key: ValueKey(_loading ? '…' : '${p?.name}/${p?.lat}'),
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: Color(0x0F000000), shape: BoxShape.circle),
                child: Center(
                  child: _loading
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: TripLook.ink2))
                      : const LineIcon(LineIcons.pinBig, size: 20, color: TripLook.ink),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _loading ? tr('이 근처를 찾고 있어요', 'Looking around here') : p?.name ?? tr('지도를 움직여 핀을 놓아요', 'Move the map to drop the pin'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: TripLook.ink),
                  ),
                  if (!_loading && p != null && (p.address.isNotEmpty || p.countryCode != null))
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(p.address.isNotEmpty ? p.address : p.countryCode!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: TripLook.ink2)),
                    ),
                ]),
              ),
            ],
          ),
        ),
        if (others.isNotEmpty && !_loading) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: others.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => _choose(others[i]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(17)),
                  child: Text(others[i].name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: TripLook.ink)),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Row(children: [
          if (widget.initial != null) ...[
            _SoftButton(
              label: tr('구글 지도', 'Google Maps'),
              onTap: () => openInGoogleMaps(name: widget.initial!.name, place: widget.initial),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: _InkButton(
              label: tr('이 장소로 정하기', 'Use this place'),
              onTap: p == null || _loading ? null : () => Navigator.pop(context, p),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// 지도 위 판: 흐림이 지도에 먹지 않으므로 거의 불투명한 흰 유리 + 머리카락 테두리 + 부드러운 그림자
class _Surface extends StatelessWidget {
  const _Surface({required this.child, this.radius = 23, this.padding = EdgeInsets.zero});
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: Colors.white, width: .8),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 2, offset: const Offset(0, 1)),
            BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 30, offset: const Offset(0, 12), spreadRadius: -8),
          ],
        ),
        child: child,
      );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child, this.width, this.onTap, this.label});
  final Widget child;
  final double? width;
  final VoidCallback? onTap;
  final String? label;
  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: SizedBox(width: width, height: 46, child: _Surface(child: child)),
        ),
      );
}

class _InkButton extends StatelessWidget {
  const _InkButton({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: onTap == null ? .4 : 1,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: TripLook.ink, borderRadius: BorderRadius.circular(24)),
              child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          ),
        ),
      );
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .06), borderRadius: BorderRadius.circular(24)),
            child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: TripLook.ink)),
          ),
        ),
      );
}

/// 가운데 핀: 검은 동그라미 머리 + 흰 점 + 가는 다리. 다리 끝이 지도 가운데를 가리킨다.
class _PinPainter extends CustomPainter {
  const _PinPainter();
  static const width = 30.0, height = 46.0;
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, r = size.width / 2;
    canvas.drawRect(Rect.fromLTWH(cx - 1.25, r * 1.6, 2.5, size.height - r * 1.6), Paint()..color = TripLook.ink);
    canvas.drawCircle(Offset(cx, r + 1.5), r, Paint()
      ..color = Colors.black.withValues(alpha: .25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawCircle(Offset(cx, r), r, Paint()..color = TripLook.ink);
    canvas.drawCircle(Offset(cx, r), r * .34, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_PinPainter old) => false;
}
