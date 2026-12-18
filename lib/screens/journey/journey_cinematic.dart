import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/journey.dart';
import '../../services/journey_seen.dart';
import '../../services/mapbox.dart';
import '../../services/routes.dart';
import '../../services/trip_steps.dart';
import '../../state/trip_store.dart';
import '../../widgets/glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import '../../widgets/motion.dart';
import '../collage/journey_map.dart';

/// 여행 마치기·다시 보기: 지도 위 여정을 따라 날아간 뒤 리캡 카드로 끝난다.
/// 어느 탭에서 열든 같은 색으로 보이게 스케줄 탭(여행 대표) 꾸미기를 따른다.
Route<void> journeyCinematicRoute({required TripStore store, required bool appDark}) => PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: Motion.duration(const Duration(milliseconds: 560)),
      reverseTransitionDuration: Motion.duration(const Duration(milliseconds: 420)),
      pageBuilder: (c, a, s) => TripScope(store: store, child: TripLook(theme: store.themes[TripTab.schedule] ?? TabTheme(), appDark: appDark, child: const JourneyCinematic())),
      transitionsBuilder: (c, a, s, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOutCubic), child: child),
    );

/// 화면 아래 여백 위 로고 줄의 높이와, 그 위에 뜨는 자막·리캡 카드의 아래 여백
const _ornamentBottom = 6.0, _floatBottom = 40.0;

class JourneyCinematic extends StatefulWidget {
  const JourneyCinematic({super.key});
  @override
  State<JourneyCinematic> createState() => _JourneyCinematicState();
}

/// 리캡에 쓰는 여행 요약
class JourneyRecap {
  JourneyRecap(Trip trip, List<TripItem> items)
      : stops = journeyStops(items),
        days = _days(trip, items),
        postcards = items.where((e) => e.hasCard).length,
        places = {for (final s in journeyStops(items)) '${s.place.lat.toStringAsFixed(4)},${s.place.lng.toStringAsFixed(4)}'}.length,
        countries = {
          for (final it in items)
            if (it.placeInfo?.countryCode?.isNotEmpty ?? false) it.placeInfo!.countryCode!.toUpperCase()
        }.length;
  final List<JourneyStop> stops;
  final int days, postcards, places, countries;

  /// 구간마다 실제 길 경로(받기 전에는 직선)
  List<RouteLeg>? legs;

  /// 이동 거리: 길을 찾은 구간은 길 길이, 못 찾은 구간(바다 건너 등)은 직선
  double get km => legs == null ? journeyDistanceKm(stops) : legsKm(legs!);

  /// 다녀온 나라 코드: 여행 나라와 장소의 나라, 처음 간 순서대로
  List<String> countryCodes(Trip trip) {
    final out = <String>[];
    void add(String? c) {
      if (c == null || c.isEmpty) return;
      final u = c.toUpperCase();
      if (!out.contains(u)) out.add(u);
    }

    for (final s in stops) {
      add(s.place.countryCode);
    }
    add(trip.country);
    return out;
  }

  static int _days(Trip trip, List<TripItem> items) {
    final s = DateTime.tryParse(trip.startDay ?? ''), e = DateTime.tryParse(trip.endDay ?? '');
    if (s != null && e != null && !e.isBefore(s)) return e.difference(s).inDays + 1;
    return {for (final it in items) it.day}.length;
  }
}

enum _Phase { loading, flying, recap }

class _JourneyCinematicState extends State<JourneyCinematic> {
  mb.MapboxMap? _map;
  mb.PointAnnotationManager? _pins;
  mb.CircleAnnotationManager? _dots;
  mb.PolylineAnnotationManager? _lines;
  mb.PolylineAnnotation? _route, _routeShadow;
  late JourneyRecap _recap;
  late String _tripId;
  _Phase _phase = _Phase.loading;
  int _at = -1; // 지금 머무는 장소
  bool _paused = false;
  bool _skip = false;
  Completer<void>? _resume;
  int _run = 0; // 다시 보기를 누르면 앞선 진행을 멈추게
  final _trail = <mb.Position>[];
  final _visited = <JourneyStop>[]; // 지나온 엽서들
  final _pinImages = <String, Uint8List>{};

  @override
  void initState() {
    super.initState();
    final store = TripScope.read(context);
    _tripId = store.trip.id;
    _recap = JourneyRecap(store.trip, store.items);
    if (!mapboxEnabled || _recap.stops.isEmpty) _phase = _Phase.recap;
  }

  Future<void> _onMapCreated(mb.MapboxMap map) async {
    _map = map;
    // 로고·출처는 자막·리캡 카드(떠 있는 상자) 아래, 화면 맨 아래에 둔다. 카드는 그만큼 올려서 가리지 않는다.
    // (Mapbox 약관상 로고·출처는 지우거나 가리거나 흐리게 할 수 없다)
    final bottom = MediaQuery.paddingOf(context).bottom + _ornamentBottom;
    await map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(mb.CompassSettings(enabled: false));
    await map.logo.updateSettings(mb.LogoSettings(position: mb.OrnamentPosition.BOTTOM_LEFT, marginBottom: bottom, marginLeft: 16));
    await map.attribution.updateSettings(mb.AttributionSettings(position: mb.OrnamentPosition.BOTTOM_RIGHT, marginBottom: bottom, marginRight: 12));
    await map.gestures.updateSettings(mb.GesturesSettings(scrollEnabled: false, pinchToZoomEnabled: false, rotateEnabled: false, pitchEnabled: false, doubleTapToZoomInEnabled: false));
    await _overview(animate: false);
  }

  Future<void> _onStyleLoaded(mb.StyleLoadedEventData _) async {
    final map = _map;
    if (map == null) return;
    final dark = TripLook.of(context).dark;
    await map.setStyleImportConfigProperty('basemap', 'theme', 'faded');
    await map.setStyleImportConfigProperty('basemap', 'lightPreset', dark ? 'night' : 'day');
    await map.setStyleImportConfigProperty('basemap', 'showPointOfInterestLabels', false);
    await map.setStyleImportConfigProperty('basemap', 'showTransitLabels', false);
    _lines = await map.annotations.createPolylineAnnotationManager();
    _dots = await map.annotations.createCircleAnnotationManager();
    _pins = await map.annotations.createPointAnnotationManager();
    _play();
  }

  // ── 진행 ─────────────────────────────────────────

  Future<void> _play() async {
    final run = ++_run;
    bool gone() => !mounted || run != _run;
    final lines = _lines, pins = _pins, dots = _dots;
    if (lines == null || pins == null || dots == null) return;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final dark = TripLook.of(context).dark;
    await lines.deleteAll();
    await pins.deleteAll();
    await dots.deleteAll();
    _route = null;
    _routeShadow = null;
    _trail.clear();
    _visited.clear();
    _skip = false;
    setState(() {
      _phase = _Phase.flying;
      _at = -1;
    });
    // 길 경로는 전체를 보여주는 동안 받아 둔다(늦으면 직선으로)
    final legsF = JourneyRoutes.instance.legs(_recap.stops);
    await _overview(animate: true, ms: 900);
    await _wait(1400);
    try {
      _recap.legs = await legsF.timeout(const Duration(seconds: 6));
    } catch (_) {
      _recap.legs = null;
    }
    if (gone()) return;
    final legs = _recap.legs ?? [for (var i = 1; i < _recap.stops.length; i++) RouteLeg.straight(_recap.stops[i - 1].place, _recap.stops[i].place)];
    final stops = _recap.stops;
    for (var i = 0; i < stops.length; i++) {
      if (gone()) return;
      if (_skip) break;
      await _waitIfPaused();
      final s = stops[i];
      final to = mb.Position(s.place.lng, s.place.lat);
      // 떠날 때 앞 장소의 자막을 내리고, 닿으면 새 자막을 올린다
      if (_at != -1) setState(() => _at = -1);
      final legKm = i == 0 ? 0.0 : haversineKm(stops[i - 1].place.lat, stops[i - 1].place.lng, s.place.lat, s.place.lng);
      final ms = Motion.reduce ? 400 : (i == 0 ? 2200 : (1300 + 260 * math.log(1 + legKm)).clamp(1300, 3400).round());
      final bearing = i == 0 ? 0.0 : _bearing(stops[i - 1].place, s.place) * .3;
      final cam = mb.CameraOptions(center: mb.Point(coordinates: to), zoom: 14.2, pitch: Motion.reduce ? 0 : 48, bearing: bearing, padding: mb.MbxEdgeInsets(top: 0, left: 0, bottom: 220, right: 0));
      if (i == 0 || Motion.reduce) {
        await _map?.flyTo(cam, mb.MapAnimationOptions(duration: ms));
        if (i > 0) await _drawLeg(legs[i - 1], dark);
      } else {
        // 지도 SDK의 비행 중에는 선 갱신이 화면에 늦게 반영되므로, 카메라와 선을 한 루프에서 함께 움직인다
        await _flyAlong(legs[i - 1], cam, legKm, ms, dark, gone);
      }
      if (gone()) return;
      if (s.item.hasCard) {
        _visited.add(s);
        await _placePins(14.2, dpr);
        HapticFeedback.lightImpact();
      } else {
        await dots.create(mb.CircleAnnotationOptions(geometry: mb.Point(coordinates: to), circleRadius: 5, circleColor: 0xFF8E8E96, circleStrokeColor: 0xFFFFFFFF, circleStrokeWidth: 2));
      }
      setState(() => _at = i);
      await _wait(s.item.hasCard ? 2300 : 1100);
    }
    if (gone()) return;
    // 건너뛰었으면 남은 엽서도 모두 놓는다
    _visited
      ..clear()
      ..addAll(stops.where((s) => s.item.hasCard));
    // 남은 경로를 한 번에 잇고 전체를 내려다본 뒤 리캡
    if (stops.length > 1) {
      await _setTrail([
        for (final l in legs)
          for (final p in l.points) mb.Position(p.$1, p.$2)
      ], dark);
    }
    setState(() => _at = -1);
    // 건너뛰었으면 아직 지나지 않은 엽서도 리캡 지도에 모두 놓는다
    for (final s in stops) {
      if (s.item.hasCard && !_visited.contains(s)) _visited.add(s);
    }
    await _overview(animate: true, ms: 1600, recap: true);
    // 멀리서 보면 가까운 엽서끼리 겹치므로 하나로 합친다
    final z = (await _map?.getCameraState())?.zoom;
    if (z != null && !gone()) await _placePins(z, dpr);
    if (gone()) return;
    HapticFeedback.mediumImpact();
    setState(() => _phase = _Phase.recap);
  }

  /// 지나온 엽서 핀을 다시 놓는다. 화면에서 겹치면 하나로 합치고, 가장 최근 엽서가 보이게 한다.
  Future<void> _placePins(double zoom, double dpr) async {
    final pins = _pins;
    if (pins == null) return;
    final recent = _visited.reversed.toList();
    final groups = clusterByScreen([for (final s in recent) (s.place.lat, s.place.lng)], zoom);
    final opts = <mb.PointAnnotationOptions>[];
    for (final g in groups) {
      final top = recent[g.first];
      final face = g.map((i) => recent[i]).firstWhere((s) => hasPinPhoto(s.item.card!), orElse: () => top);
      final key = '${face.item.id}/${g.length}';
      final img = _pinImages[key] ??= await postcardPinImage(face.item.card!, dpr: dpr, count: g.length);
      opts.add(mb.PointAnnotationOptions(geometry: mb.Point(coordinates: mb.Position(top.place.lng, top.place.lat)), image: img, iconSize: 1, iconEmissiveStrength: 1));
    }
    await pins.deleteAll();
    await pins.createMulti(opts.reversed.toList());
  }

  /// 앞 장소에서 다음 장소로: 카메라는 살짝 멀어졌다 다가가며 길을 따라 날고, 선은 카메라 중심과 함께 자란다
  Future<void> _flyAlong(RouteLeg leg, mb.CameraOptions end, double km, int ms, bool dark, bool Function() gone) async {
    final map = _map;
    if (map == null) return;
    final st = await map.getCameraState();
    final z0 = st.zoom, z1 = end.zoom ?? z0;
    final p0 = st.pitch, p1 = end.pitch ?? p0;
    final b0 = st.bearing;
    final db = ((((end.bearing ?? b0) - b0) + 540) % 360) - 180; // 짧은 쪽으로 돈다
    final c0 = st.center.coordinates;
    final arc = (math.log(1 + km) / math.ln2 * .9).clamp(0.0, 5.0);
    // 지난 구간의 선은 그대로 두고 지금 구간의 선만 새로 그린다(점이 쌓일수록 매 프레임 보내는 양이 늘어 버벅이지 않게)
    _route = null;
    _routeShadow = null;
    final start = DateTime.now();
    var lastLine = DateTime.fromMillisecondsSinceEpoch(0);
    Future<void>? line;
    while (true) {
      if (gone()) return;
      final t = (DateTime.now().difference(start).inMilliseconds / ms).clamp(0.0, 1.0);
      final e = Curves.easeInOutCubic.transform(t);
      final path = leg.upTo(e);
      final head = path.last;
      // 출발할 때의 화면 중심에서 길 위 지금 점으로 부드럽게 옮겨 간다
      final w = Curves.easeOut.transform((t * 3).clamp(0.0, 1.0));
      final lng = c0.lng + (head.$1 - c0.lng) * w, lat = c0.lat + (head.$2 - c0.lat) * w;
      final hump = math.sin(math.pi * e);
      final frame = DateTime.now();
      final cam = map.setCamera(mb.CameraOptions(
        center: mb.Point(coordinates: mb.Position(lng, lat)),
        zoom: z0 + (z1 - z0) * e - arc * hump,
        pitch: p0 + (p1 - p0) * e - 18 * hump,
        bearing: b0 + db * e,
        padding: end.padding,
      ));
      // 선은 카메라와 함께, 이전 갱신이 끝났고 1/20초가 지났을 때만(끝 프레임은 꼭)
      if (line == null && (t >= 1 || frame.difference(lastLine).inMilliseconds >= 50)) {
        lastLine = frame;
        line = _setTrail([for (final p in path) mb.Position(p.$1, p.$2)], dark).whenComplete(() => line = null);
      }
      await cam;
      if (t >= 1) break;
      // 한 프레임(16ms)에서 이번에 쓴 시간을 빼고 기다린다
      final spent = DateTime.now().difference(frame).inMilliseconds;
      await Future<void>.delayed(Duration(milliseconds: math.max(0, 16 - spent)));
    }
    await line;
    await _setTrail([for (final p in leg.points) mb.Position(p.$1, p.$2)], dark);
    _trail.addAll([for (final p in leg.points) mb.Position(p.$1, p.$2)]);
  }

  /// 한 구간을 바로 잇는다(모션 줄이기)
  Future<void> _drawLeg(RouteLeg leg, bool dark) async {
    _route = null;
    _routeShadow = null;
    _trail.addAll([for (final p in leg.points) mb.Position(p.$1, p.$2)]);
    await _setTrail([for (final p in leg.points) mb.Position(p.$1, p.$2)], dark);
  }

  Future<void> _setTrail(List<mb.Position> pts, bool dark) async {
    final lines = _lines;
    if (lines == null || pts.length < 2) return;
    final r = _route;
    if (r == null) {
      // 리퀴드 글라스 같은 길: 흐린 그림자 위에 반투명한 흰 유리 몸통과 밝은 테두리
      // 구간마다 선 한 쌍(그림자 + 몸통)을 만들고, 그 구간이 자라는 동안만 고친다
      _routeShadow = await lines.create(mb.PolylineAnnotationOptions(
        geometry: mb.LineString(coordinates: pts),
        lineColor: dark ? 0x66000000 : 0x521D1D1F,
        lineWidth: 10,
        lineBlur: 5,
        lineJoin: mb.LineJoin.ROUND,
        lineEmissiveStrength: 1,
      ));
      _route = await lines.create(mb.PolylineAnnotationOptions(
        geometry: mb.LineString(coordinates: pts),
        lineColor: dark ? 0x8CFFFFFF : 0xD9FFFFFF,
        lineWidth: 5,
        lineBorderColor: dark ? 0xE6FFFFFF : 0xFFFFFFFF,
        lineBorderWidth: 1.2,
        lineJoin: mb.LineJoin.ROUND,
        // 밤 조명(night)에서도 어두워지지 않게
        lineEmissiveStrength: 1,
      ));
    } else {
      r.geometry = mb.LineString(coordinates: pts);
      final sh = _routeShadow;
      if (sh != null) {
        sh.geometry = r.geometry;
        await lines.update(sh);
      }
      await lines.update(r);
    }
  }

  Future<void> _overview({required bool animate, int ms = 1200, bool recap = false}) async {
    final map = _map;
    final b = journeyBounds(_recap.stops);
    if (map == null || b == null) return;
    final h = MediaQuery.sizeOf(context).height;
    // 위쪽은 닫기 단추와 Mapbox 로고 자리를 비운다
    final pad = mb.MbxEdgeInsets(top: MediaQuery.paddingOf(context).top + 120, left: 48, bottom: recap ? h * .52 : 140, right: 48);
    final mb.CameraOptions cam;
    if ((b.north - b.south).abs() + (b.east - b.west).abs() < 1e-4) {
      cam = mb.CameraOptions(center: mb.Point(coordinates: mb.Position(b.west, b.south)), zoom: 13, pitch: 0, bearing: 0, padding: pad);
    } else {
      // 지금 카메라에 남은 여백(padding)과 겹치지 않도록 여백을 넣은 새 계산을 쓴다
      cam = await map.cameraForCoordinatesPadding(
        [for (final s in _recap.stops) mb.Point(coordinates: mb.Position(s.place.lng, s.place.lat))],
        mb.CameraOptions(padding: mb.MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0), bearing: 0, pitch: 0),
        pad,
        14,
        null,
      );
    }
    if (animate) {
      await map.flyTo(cam, mb.MapAnimationOptions(duration: Motion.reduce ? 300 : ms));
    } else {
      await map.setCamera(cam);
    }
  }

  static double _bearing(Place a, Place b) {
    double rad(double d) => d * math.pi / 180;
    final y = math.sin(rad(b.lng - a.lng)) * math.cos(rad(b.lat));
    final x = math.cos(rad(a.lat)) * math.sin(rad(b.lat)) - math.sin(rad(a.lat)) * math.cos(rad(b.lat)) * math.cos(rad(b.lng - a.lng));
    final deg = math.atan2(y, x) * 180 / math.pi;
    return deg > 180 ? deg - 360 : deg;
  }

  Future<void> _wait(int ms) async {
    var left = ms;
    while (left > 0 && mounted && !_skip) {
      await _waitIfPaused();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      left -= 100;
    }
  }

  Future<void> _waitIfPaused() async {
    while (_paused && mounted && !_skip) {
      _resume = Completer<void>();
      await _resume!.future;
    }
  }

  void _togglePause() {
    if (_phase != _Phase.flying) return;
    setState(() => _paused = !_paused);
    if (!_paused) _resume?.complete();
  }

  void _skipToRecap() {
    _skip = true;
    _paused = false;
    _resume?.complete();
  }

  @override
  void dispose() {
    // 한 번 보면 스케줄 탭의 "여행 마치기"는 사라지고 콜라주 지도의 "여정 다시 보기"로만 본다
    JourneySeen.instance.mark(_tripId);
    _run++;
    _resume?.complete();
    super.dispose();
  }

  // ── 화면 ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final store = TripScope.of(context);
    final pad = MediaQuery.paddingOf(context);
    final surface = look.dark ? const Color(0xFF17171A) : const Color(0xFFF7F7F9);
    final cur = _at >= 0 && _at < _recap.stops.length ? _recap.stops[_at] : null;
    return Material(
      color: surface,
      child: Stack(children: [
        if (mapboxEnabled && _recap.stops.isNotEmpty)
          Positioned.fill(
            child: mb.MapWidget(
              key: const ValueKey('journey-cinematic'),
              styleUri: mb.MapboxStyles.STANDARD,
              onMapCreated: _onMapCreated,
              onStyleLoadedListener: _onStyleLoaded,
            ),
          ),
        // 가장자리는 바탕색으로 부드럽게 사라진다(지도는 플랫폼 뷰라 흐림 대신 페이드)
        Positioned.fill(child: IgnorePointer(child: MapVignette(color: surface, strength: _phase == _Phase.recap ? 1 : .75))),
        // 화면을 누르면 일시정지
        Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: _togglePause)),
        // 제목
        Positioned(
          left: 24,
          right: 24,
          top: pad.top + 16,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _phase == _Phase.recap ? 0 : 1,
              duration: const Duration(milliseconds: 400),
              child: Column(children: [
                Text(store.title,
                    textAlign: TextAlign.center, style: look.glass(TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: look.dark ? Colors.white : TripLook.ink, letterSpacing: -.4))),
                if (_paused) ...[
                  const SizedBox(height: 6),
                  Text(tr('일시정지 · 누르면 이어서 봐요', 'Paused · tap to continue'), style: TextStyle(fontSize: 13, color: look.dark ? Colors.white70 : TripLook.ink2)),
                ],
              ]),
            ),
          ),
        ),
        // 닫기·건너뛰기
        Positioned(
          right: 14,
          top: pad.top + 8,
          child: Row(children: [
            if (_phase == _Phase.flying) _Pill(label: tr('건너뛰기', 'Skip'), onTap: _skipToRecap),
            const SizedBox(width: 8),
            _Pill(icon: LineIcons.close16, label: tr('닫기', 'Close'), onTap: () => Navigator.of(context).maybePop()),
          ]),
        ),
        // 지금 장소의 엽서 자막
        Positioned(
          left: 20,
          right: 20,
          bottom: pad.bottom + _floatBottom,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0, .25), end: Offset.zero).animate(a), child: child),
            ),
            child: cur == null || _phase != _Phase.flying ? const SizedBox(key: ValueKey('none')) : _Caption(key: ValueKey(cur.item.id), stop: cur, first: _recap.stops.first.item.day),
          ),
        ),
        // 리캡
        if (_phase == _Phase.recap)
          Positioned(
            left: 16,
            right: 16,
            bottom: pad.bottom + _floatBottom,
            child: _RecapCard(recap: _recap, store: store, onReplay: mapboxEnabled && _recap.stops.isNotEmpty ? _play : null),
          ),
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback onTap;
  final LineIconData? icon;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Glass(
          blur: 0, // 지도 위: 흐림이 먹지 않으니 비용만 줄인다
          radius: 18,
          opacity: look.dark ? .3 : .7,
          tint: look.glassTint,
          padding: EdgeInsets.symmetric(horizontal: icon == null ? 14 : 11, vertical: 9),
          child: icon == null ? Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.panelInk)) : LineIcon(icon!, color: look.panelInk),
        ),
      ),
    );
  }
}

/// 장소에 닿을 때 아래에 올라오는 엽서 자막: 날짜·장소·메모
class _Caption extends StatelessWidget {
  const _Caption({super.key, required this.stop, required this.first});
  final JourneyStop stop;
  final String first;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final it = stop.item;
    final media = it.card?.media.firstOrNull;
    final d0 = DateTime.tryParse(first), d = DateTime.tryParse(it.day);
    final dayN = d0 == null || d == null ? null : d.difference(d0).inDays + 1;
    final memo = it.card?.memo.trim() ?? '';
    // 지도(플랫폼 뷰)는 유리 흐림이 먹지 않으므로 거의 불투명하게
    return Glass(
      blur: 0,
      radius: 32,
      opacity: look.dark ? .9 : .94,
      tint: look.glassTint,
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        if (media != null)
          Container(
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
            child: ClipRRect(borderRadius: BorderRadius.circular(19), child: MediaView(media)),
          ),
        if (media != null) const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(
              [if (dayN != null) 'Day $dayN', '${it.day.substring(5, 7)}.${it.day.substring(8, 10)}', if (it.time.isNotEmpty) it.time].join('  ·  '),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: look.panelInk2, letterSpacing: .3),
            ),
            const SizedBox(height: 3),
            Text(stop.place.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: look.panelInk)),
            if (memo.isNotEmpty || it.text.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(memo.isNotEmpty ? memo : it.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: look.panelInk2, height: 1.3)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// 여행 요약 카드: 이번 여정 · 제목, 큰 칸(거리·다녀온 곳·일수), 엽서·방문한 나라, 걸음 수
class _RecapCard extends StatelessWidget {
  const _RecapCard({required this.recap, required this.store, required this.onReplay});
  final JourneyRecap recap;
  final TripStore store;
  final VoidCallback? onReplay;

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final km = recap.km;
    final kmText = km >= 100 ? km.round().toString() : km.toStringAsFixed(1);
    final panel = look.dark ? Colors.white.withValues(alpha: .08) : const Color(0xFFEDEDF0);
    final ink = look.panelInk, ink2 = look.panelInk2;
    TextStyle label() => TextStyle(fontSize: 12.5, color: ink2);
    TextStyle big(double size) => TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: ink, height: 1.05, letterSpacing: -.5);
    final countries = recap.countryCodes(store.trip);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.duration(const Duration(milliseconds: 600)),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 40 * (1 - t)), child: child)),
      child: Glass(
        blur: 0,
        radius: 38,
        opacity: .98,
        tint: look.glassTint,
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('이번 여정', 'This journey'), style: TextStyle(fontSize: 13, height: 1.1, color: ink2)),
          Text(store.title, textAlign: TextAlign.center, style: TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w800, color: ink, letterSpacing: -.4)),
          const SizedBox(height: 14),
          // 큰 칸: 왼쪽 거리·다녀온 곳, 오른쪽 일수
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(28)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('거리', 'Distance'), style: label()),
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tr('약 ${kmText}km', '~$kmText km'), style: big(30))),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text(tr('다녀온 곳', 'Places'), style: label()),
                    const SizedBox(width: 8),
                    Text(tr('${recap.places}곳', '${recap.places}'), style: big(24)),
                  ]),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
                Text(tr('일수', 'Days'), style: label()),
                Text(tr('${recap.days}일', '${recap.days}d'), style: big(64)),
              ]),
            ]),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Container(
                height: 76,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(26)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('엽서', 'Postcards'), style: label()),
                  const Spacer(),
                  Text(tr('${recap.postcards}장', '${recap.postcards}'), style: big(26)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 76,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(26)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(tr('방문한 나라', 'Countries'), style: label()),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(countries.isEmpty ? '—' : countries.map(flagEmoji).join(' '), style: TextStyle(fontSize: 24, color: ink, height: 1.1)),
                  ),
                ]),
              ),
            ),
          ]),
          _StepsCell(store: store, color: panel),
          const SizedBox(height: 14),
          Row(children: [
            if (onReplay != null) Expanded(child: _CardButton(label: tr('다시 보기', 'Replay'), filled: false, onTap: onReplay!)),
            if (onReplay != null) const SizedBox(width: 10),
            Expanded(child: _CardButton(label: tr('닫기', 'Close'), filled: true, onTap: () => Navigator.of(context).maybePop())),
          ]),
        ]),
      ),
    );
  }
}

/// 나라 코드(ISO alpha-2) → 국기 이모지
String flagEmoji(String cc) {
  final c = cc.toUpperCase();
  if (c.length != 2) return '🏳️';
  return String.fromCharCodes([0x1F1E6 + c.codeUnitAt(0) - 65, 0x1F1E6 + c.codeUnitAt(1) - 65]);
}

/// 걸음 수 칸: 리캡이 뜨면 건강 앱(Apple 건강·헬스 커넥트)에서 여행 기간 걸음 수를 읽는다
class _StepsCell extends StatefulWidget {
  const _StepsCell({required this.store, required this.color});
  final TripStore store;
  final Color color;
  @override
  State<_StepsCell> createState() => _StepsCellState();
}

class _StepsCellState extends State<_StepsCell> {
  /// 다시 보기를 해도 다시 묻지 않게 앱이 켜져 있는 동안 기억한다
  static final _cache = <String, TripSteps>{};
  TripSteps? _r;
  bool _loading = false;
  bool _installTried = false;

  @override
  void initState() {
    super.initState();
    _r = _cache[widget.store.trip.id];
    if (_r == null) _load();
  }

  Future<void> _load() async {
    final range = tripStepsRange(widget.store.trip, widget.store.items, DateTime.now());
    if (range == null) return;
    setState(() => _loading = true);
    final r = await readTripSteps(range.start, range.end);
    if (r.state == StepsState.ok) _cache[widget.store.trip.id] = r;
    if (mounted) {
      setState(() {
        _r = r;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final r = _r;
    if (!_loading && r?.state == StepsState.unsupported) return const SizedBox.shrink();
    String value;
    String? note;
    VoidCallback? onTap;
    if (_loading) {
      value = '…';
    } else if (r == null) {
      value = tr('불러오기', 'Load');
      onTap = _load;
    } else if (r.state == StepsState.needsApp) {
      value = tr('연결하기', 'Connect');
      // Play 스토어가 없는 기기(에뮬레이터 등)에서는 설치 화면이 열리지 않는다
      note = _installTried ? tr('헬스 커넥트를 설치해 주세요', 'Install Health Connect') : tr('헬스 커넥트가 필요해요', 'Needs Health Connect');
      onTap = () async {
        setState(() => _installTried = true);
        await installHealthConnect();
        await _load();
      };
    } else if (r.state == StepsState.denied) {
      value = tr('허용하기', 'Allow');
      note = tr('건강 앱 권한이 꺼져 있어요', 'Health access is off');
      onTap = _load;
    } else if (r.steps == 0) {
      value = '—';
      note = tr('이 폰에 걸음 기록이 없어요', 'No steps on this phone');
    } else {
      value = tr('${_fmt(r.steps)}걸음', _fmt(r.steps));
      if (r.partial) note = tr('30일 전 기록은 빠졌어요', 'Older than 30 days left out');
    }
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(26)),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(tr('걸음 수', 'Steps'), style: TextStyle(fontSize: 12.5, color: look.panelInk2)),
              if (note != null) Text(note, style: TextStyle(fontSize: 11, color: look.panelInk2)),
            ]),
          ),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: look.panelInk, letterSpacing: -.4)),
        ]),
      ),
    );
  }

  static String _fmt(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({required this.label, required this.filled, required this.onTap});
  final String label;
  final bool filled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          // 포인트 색 없이: 채운 단추는 글자색(먹색·흰색) 그대로
          color: filled ? look.panelInk : (look.dark ? Colors.white.withValues(alpha: .1) : Colors.white),
          borderRadius: BorderRadius.circular(24),
          border: filled ? null : Border.all(color: look.panelInk.withValues(alpha: .12)),
        ),
        child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: filled ? (look.dark ? const Color(0xFF111114) : Colors.white) : look.panelInk)),
      ),
    );
  }
}
