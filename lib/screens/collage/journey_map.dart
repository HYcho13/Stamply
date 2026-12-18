import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/journey.dart';
import '../../services/mapbox.dart';
import '../../services/media_files.dart';
import '../../services/routes.dart';
import '../../state/trip_store.dart';
import '../../widgets/glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/liquid_glass.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import '../../widgets/motion.dart';
import '../journey/journey_cinematic.dart';
import 'media_viewer.dart';

/// 콜라주 탭의 "지도로 보기": 위는 바랜 지도에 엽서 핀, 아래는 날짜별 일정 목록.
class JourneyMapView extends StatefulWidget {
  const JourneyMapView({super.key, this.topInset = 0, this.bottomInset = 0});

  /// 머리글(탭 바·제목)이 덮는 위쪽 높이
  final double topInset;

  /// 아래 떠 있는 보기 전환 막대가 덮는 높이(목록 끝 여백)
  final double bottomInset;

  @override
  State<JourneyMapView> createState() => _JourneyMapViewState();
}

/// 지도가 또렷이 보이는 위쪽 비율(그 아래는 바탕색으로 스며든다), 목록 시트가 처음 덮는 비율
const _mapFrac = .62;
const _sheetFrac = .46;

/// 핀 한 변(논리 픽셀)
const _pinSide = 54.0;

class _JourneyMapViewState extends State<JourneyMapView> with SingleTickerProviderStateMixin {
  mb.MapboxMap? _map;
  mb.PointAnnotationManager? _pins;
  mb.CircleAnnotationManager? _dots;
  mb.PolylineAnnotationManager? _lines;
  bool _styleReady = false;
  String _sig = '';
  bool _syncing = false, _syncAgain = false;
  final _pinItems = <String, List<TripItem>>{};
  List<JourneyStop> _stops = const [];
  String _clusterSig = '';
  mb.PolylineAnnotation? _line;
  final _pinImages = <String, Uint8List>{};
  final _sheet = DraggableScrollableController();
  double _vh = 0;
  bool? _dark;

  /// 전체 보기: 목록이 아래로 내려가고 지도가 화면 전체에 보인다
  bool _full = false;
  late final _fullAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));
  late final _fullT = CurvedAnimation(parent: _fullAnim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInOutCubic);

  /// 처음 열 때 지구본에서 여행지로 다가가는 비행을 했는지
  bool _introDone = false;
  mb.ViewportState? _startCam;

  @override
  void dispose() {
    _fullT.dispose();
    _fullAnim.dispose();
    _sheet.dispose();
    super.dispose();
  }

  /// 지도 아래쪽에서 목록(또는 떠 있는 막대)이 덮는 높이. 카메라 여백에 쓴다.
  double get _hidden => _full ? widget.bottomInset : _vh * _sheetFrac;

  /// 로고·출처 표시는 지워선 안 되므로 목록 시트(전체 보기면 아래 막대) 위로 올린다
  Future<void> _placeLogo() async {
    final map = _map;
    if (map == null) return;
    final lift = _full ? widget.bottomInset : _vh * _sheetFrac + 6;
    await map.logo.updateSettings(mb.LogoSettings(marginBottom: lift, marginLeft: 12));
    await map.attribution.updateSettings(mb.AttributionSettings(marginBottom: lift, marginRight: 8));
  }

  void _setFull(bool on) {
    if (on == _full) return;
    HapticFeedback.selectionClick();
    setState(() => _full = on);
    if (on && _sheet.isAttached && _sheet.size > _sheetFrac + .01) {
      _sheet.animateTo(_sheetFrac, duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
    }
    if (Motion.reduce) {
      _fullAnim.value = on ? 1 : 0;
    } else if (on) {
      _fullAnim.forward();
    } else {
      _fullAnim.reverse();
    }
    _placeLogo();
    _fitAll(_stops, ms: 600);
  }

  /// 지도를 처음 만들 때의 카메라: 여행지를 가운데 둔 지구본
  mb.ViewportState? _globeCam(List<JourneyStop> stops) {
    final b = journeyBounds(stops);
    if (b == null) return null;
    return mb.CameraViewportState(
      center: mb.Point(coordinates: mb.Position((b.west + b.east) / 2, (b.south + b.north) / 2)),
      zoom: 1.4,
      bearing: 0,
      pitch: 0,
    );
  }

  // ── 지도 ─────────────────────────────────────────

  Future<void> _onMapCreated(mb.MapboxMap map) async {
    _map = map;
    await map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));
    await map.compass.updateSettings(mb.CompassSettings(enabled: false));
    await _placeLogo();
  }

  Future<void> _onStyleLoaded(mb.StyleLoadedEventData _) async {
    final map = _map;
    if (map == null) return;
    await _applyStyle();
    // 먼저 만든 층이 아래: 선 → 점 → 엽서 핀
    _lines = await map.annotations.createPolylineAnnotationManager();
    _dots = await map.annotations.createCircleAnnotationManager();
    _pins = await map.annotations.createPointAnnotationManager();
    _pins!.tapEvents(onTap: (a) {
      final its = _pinItems[a.id];
      if (its == null || !mounted) return;
      if (its.length == 1) {
        _open(its.first);
      } else {
        _zoomInto(its);
      }
    });
    _styleReady = true;
    _sig = '';
    if (mounted) setState(() {});
  }

  /// 이미지처럼 바랜 기본 지도: Standard 스타일의 faded 테마, 잡다한 라벨은 끈다
  Future<void> _applyStyle() async {
    final map = _map;
    if (map == null) return;
    final dark = _dark ?? false;
    await map.setStyleImportConfigProperty('basemap', 'theme', 'faded');
    await map.setStyleImportConfigProperty('basemap', 'lightPreset', dark ? 'night' : 'day');
    await map.setStyleImportConfigProperty('basemap', 'showPointOfInterestLabels', false);
    await map.setStyleImportConfigProperty('basemap', 'showTransitLabels', false);
    await map.setStyleImportConfigProperty('basemap', 'show3dObjects', false);
  }

  /// 선과 핀을 지금 일정에 맞춘다(여러 번 불려도 한 번씩 차례로)
  Future<void> _sync(List<JourneyStop> stops, {required bool fit}) async {
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    _stops = stops;
    try {
      final lines = _lines;
      if (lines == null) return;
      await lines.deleteAll();
      _line = null;
      // 받아 둔 길이 있으면 바로, 없으면 직선으로 그린 뒤 길을 받아 바꾼다
      if (stops.length > 1) {
        await _drawLine([for (var i = 1; i < stops.length; i++) JourneyRoutes.instance.cached(stops[i - 1].place, stops[i].place)]);
      }
      _clusterSig = '';
      await _recluster();
      if (fit) _intro(stops);
      if (stops.length > 1) {
        final legs = await JourneyRoutes.instance.legs(stops);
        if (mounted && identical(stops, _stops)) await _drawLine(legs);
      }
    } finally {
      _syncing = false;
    }
    if (_syncAgain && mounted) {
      _syncAgain = false;
      _sig = '';
      setState(() {});
    }
  }

  Future<void> _drawLine(List<RouteLeg> legs) async {
    final lines = _lines;
    if (lines == null) return;
    final geo = mb.LineString(coordinates: [
      for (final l in legs)
        for (final p in l.points) mb.Position(p.$1, p.$2)
    ]);
    final l = _line;
    if (l == null) {
      _line = await lines.create(mb.PolylineAnnotationOptions(
        geometry: geo,
        lineColor: (_dark ?? false) ? 0xD9FFFFFF : 0xFF8E8E96,
        lineWidth: 3,
        lineJoin: mb.LineJoin.ROUND,
        // 밤 조명(night)에서도 어두워지지 않게
        lineEmissiveStrength: 1,
      ));
    } else {
      l.geometry = geo;
      await lines.update(l);
    }
  }

  /// 지금 확대 수준에서 너무 가까운 엽서 핀은 하나로 합친다(가려지지 않게). 지도가 멈출 때마다 다시 맞춘다.
  bool _clustering = false, _clusterAgain = false;
  Future<void> _recluster() async {
    if (_clustering) {
      _clusterAgain = true;
      return;
    }
    _clustering = true;
    try {
      await _reclusterNow();
    } finally {
      _clustering = false;
    }
    if (_clusterAgain && mounted) {
      _clusterAgain = false;
      await _recluster();
    }
  }

  Future<void> _reclusterNow() async {
    final map = _map, pins = _pins, dots = _dots;
    if (map == null || pins == null || dots == null) return;
    final zoom = (await map.getCameraState()).zoom;
    final cards = _stops.where((s) => s.item.hasCard).toList();
    final groups = clusterByScreen([for (final s in cards) (s.place.lat, s.place.lng)], zoom);
    final sig = '${[for (final g in groups) g.map((i) => cards[i].item.id).join(',')].join('|')}#${_stops.length}';
    if (sig == _clusterSig) return;
    _clusterSig = sig;
    final dpr = mounted ? MediaQuery.devicePixelRatioOf(context) : 3.0;
    await pins.deleteAll();
    await dots.deleteAll();
    _pinItems.clear();
    // 엽서가 없는 일정은 작은 점. 엽서 핀이 덮는 자리의 점은 그리지 않는다.
    final pinPts = [for (final g in groups) (cards[g.first].place.lat, cards[g.first].place.lng)];
    for (final s in _stops.where((s) => !s.item.hasCard)) {
      final covered = clusterByScreen([...pinPts, (s.place.lat, s.place.lng)], zoom, px: 30).any((g) => g.length > 1 && g.contains(pinPts.length));
      if (covered) continue;
      await dots.create(mb.CircleAnnotationOptions(
        geometry: mb.Point(coordinates: mb.Position(s.place.lng, s.place.lat)),
        circleRadius: 5,
        circleColor: 0xFF8E8E96,
        circleStrokeColor: 0xFFFFFFFF,
        circleStrokeWidth: 2,
      ));
    }
    for (final g in groups) {
      final first = cards[g.first];
      // 핀 그림은 묶음에서 사진이 있는 첫 엽서(영상뿐인 엽서는 사진을 그릴 수 없다)
      final face = g.map((i) => cards[i]).firstWhere((s) => hasPinPhoto(s.item.card!), orElse: () => first);
      final key = '${face.item.id}/${face.item.card!.media.firstOrNull?.path}/${g.length}';
      final img = _pinImages[key] ??= await postcardPinImage(face.item.card!, dpr: dpr, count: g.length);
      final a = await pins.create(mb.PointAnnotationOptions(
        geometry: mb.Point(coordinates: mb.Position(first.place.lng, first.place.lat)),
        image: img,
        iconSize: 1,
        iconEmissiveStrength: 1,
      ));
      _pinItems[a.id] = [for (final i in g) cards[i].item];
    }
  }

  /// 처음 열 때: 여행지를 가운데 둔 지구본에서 천천히 다가간다(한 번만).
  /// 지도가 서서히 나타나는 동안 기다렸다가, 감속하며 한 번에 날아간다.
  Future<void> _intro(List<JourneyStop> stops) async {
    if (_introDone) {
      await _fitAll(stops, ms: 600);
      return;
    }
    _introDone = true;
    if (Motion.reduce) {
      await _fitAll(stops, ms: 0);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    await _fitAll(stops, ms: 2600, fly: true);
  }

  /// 합쳐진 핀을 누르면 그 엽서들이 갈라져 보이도록 다가간다
  Future<void> _zoomInto(List<TripItem> its) async {
    final stops = _stops.where((s) => its.any((e) => e.id == s.item.id)).toList();
    final b = journeyBounds(stops);
    final map = _map;
    if (b == null || map == null) return;
    final zoom = (await map.getCameraState()).zoom;
    final hidden = _hidden;
    await map.easeTo(
      mb.CameraOptions(
        center: mb.Point(coordinates: mb.Position((b.west + b.east) / 2, (b.south + b.north) / 2)),
        zoom: math.min(18.0, zoom + 2.5),
        padding: mb.MbxEdgeInsets(top: widget.topInset, left: 0, bottom: hidden, right: 0),
      ),
      mb.MapAnimationOptions(duration: 600),
    );
  }

  /// 목록 시트 위로 보이는 지도 구역(전체 보기면 화면 전체)에 모든 장소를 담는다.
  /// [ms]가 0이면 바로, [fly]면 높이 떴다 내려오는 비행으로 옮긴다.
  Future<void> _fitAll(List<JourneyStop> stops, {int ms = 600, bool fly = false}) async {
    final map = _map;
    final b = journeyBounds(stops);
    if (map == null || b == null) return;
    final hidden = _hidden;
    final pad = mb.MbxEdgeInsets(top: widget.topInset + _pinSide * .7, left: 36 + _pinSide / 2, bottom: hidden + _pinSide * .7, right: 36 + _pinSide / 2);
    mb.CameraOptions cam;
    if (stops.length == 1 || (b.north - b.south).abs() + (b.east - b.west).abs() < 1e-4) {
      cam = mb.CameraOptions(center: mb.Point(coordinates: mb.Position(b.west, b.south)), zoom: 13.5, padding: pad);
    } else {
      // 지금 카메라에 남은 여백(padding)과 겹치지 않도록 여백을 넣은 새 계산을 쓴다
      cam = await map.cameraForCoordinatesPadding(
        [for (final s in stops) mb.Point(coordinates: mb.Position(s.place.lng, s.place.lat))],
        mb.CameraOptions(padding: mb.MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0), bearing: 0, pitch: 0),
        pad,
        15,
        null,
      );
    }
    if (ms <= 0) {
      await map.setCamera(cam);
    } else if (fly) {
      await map.flyTo(cam, mb.MapAnimationOptions(duration: ms));
    } else {
      await map.easeTo(cam, mb.MapAnimationOptions(duration: ms));
    }
  }

  Future<void> _focus(JourneyStop s) async {
    final map = _map;
    if (map == null) return;
    final hidden = _hidden;
    if (_sheet.isAttached && _sheet.size > _sheetFrac + .01) {
      _sheet.animateTo(_sheetFrac, duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
    }
    await map.flyTo(
      mb.CameraOptions(
        center: mb.Point(coordinates: mb.Position(s.place.lng, s.place.lat)),
        zoom: 14.5,
        padding: mb.MbxEdgeInsets(top: widget.topInset, left: 0, bottom: hidden, right: 0),
      ),
      mb.MapAnimationOptions(duration: 900),
    );
  }

  void _open(TripItem it) {
    if (!it.hasCard) return;
    HapticFeedback.selectionClick();
    Navigator.of(context).push(mediaViewerRoute(item: it, index: 0, heroPrefix: 'journey'));
  }

  // ── 화면 ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final look = TripLook.of(context);
    final ordered = journeyOrder(store.items);
    final stops = journeyStops(store.items);

    if (_dark != look.dark) {
      final first = _dark == null;
      _dark = look.dark;
      if (!first && _styleReady) {
        _applyStyle();
        _sig = '';
      }
    }
    if (_styleReady) {
      final sig = [for (final s in stops) '${s.item.id}/${s.place.lat},${s.place.lng}/${s.item.card?.media.firstOrNull?.path}'].join('|');
      if (sig != _sig) {
        final fit = _sig.isEmpty;
        _sig = sig;
        WidgetsBinding.instance.addPostFrameCallback((_) => _sync(stops, fit: fit));
      }
    }

    final surface = look.dark ? const Color(0xFF17171A) : const Color(0xFFF7F7F9);
    return LayoutBuilder(builder: (context, box) {
      _vh = box.maxHeight;
      return Stack(children: [
        // 지도는 늘 화면 전체에 깔고, 목록이 덮는 만큼은 카메라 여백으로 비켜 간다(전체 보기 때 지도 크기가 바뀌지 않게)
        Positioned.fill(
          child: mapboxEnabled
              ? mb.MapWidget(
                  key: const ValueKey('journey-map'),
                  styleUri: mb.MapboxStyles.STANDARD,
                  // 안드로이드에서 지도를 플러터 텍스처로 합성해야 아래 일정 목록의 유리 흐림이 지도에 먹는다
                  textureView: true,
                  // ignore: experimental_member_use
                  androidHostingMode: mb.AndroidPlatformViewHostingMode.TLHC_VD,
                  viewport: _startCam ??= _globeCam(stops),
                  onMapCreated: _onMapCreated,
                  onStyleLoadedListener: _onStyleLoaded,
                  onMapIdleListener: (_) => _recluster(),
                  gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
                )
              : _NoMap(topInset: widget.topInset),
        ),
        // 스타일이 다 불러와질 때까지는 바탕색으로 가려 두었다가 서서히 드러낸다(빈 회색 지구본이 번쩍 보이지 않게)
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _styleReady || !mapboxEnabled ? 0 : 1,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut,
              child: ColoredBox(color: surface),
            ),
          ),
        ),
        // 이미지처럼 지도 가장자리가 바탕으로 스며든다. 전체 보기면 화면 끝까지 늘어난다.
        AnimatedBuilder(
          animation: _fullT,
          builder: (context, _) => Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: _vh * (_mapFrac + (1 - _mapFrac) * _fullT.value),
            child: IgnorePointer(child: MapVignette(color: surface)),
          ),
        ),
        // 비네트 아래 지도는 덮지 않는다: 아래 일정 목록이 유리판이라 지도가 흐리게 옅게 비친다.
        // 다만 화면 맨 아래는 지구본 밖 우주색이 비쳐 띠처럼 보이므로 바탕색으로 서서히 덮는다(전체 보기면 걷힌다)
        AnimatedBuilder(
          animation: _fullT,
          builder: (context, _) => Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _vh * .3,
            child: IgnorePointer(
              child: Opacity(
                opacity: 1 - _fullT.value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [surface.withValues(alpha: 0), surface.withValues(alpha: .92)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // 지도는 플랫폼 뷰라 머리글 흐림이 먹지 않는다: 위쪽을 바탕색으로 덮어 제목이 읽히게
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: widget.topInset + 36,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [surface.withValues(alpha: .96), surface.withValues(alpha: .82), surface.withValues(alpha: 0)],
                  stops: const [0, .62, 1],
                ),
              ),
            ),
          ),
        ),
        // 목록을 올리면 지도 위 핀·선·지명이 목록 글자와 겹치지 않게 지도를 바탕색으로 덮는다
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _sheet,
              builder: (context, _) {
                final k = _sheet.isAttached ? ((_sheet.size - _sheetFrac) / .14).clamp(0.0, 1.0) : 0.0;
                // 다 덮지 않고 반쯤만: 올려도 유리 시트 뒤로 지도가 흐리게 비친다
                return k <= 0 ? const SizedBox.shrink() : ColoredBox(color: surface.withValues(alpha: .45 * Curves.easeOut.transform(k)));
              },
            ),
          ),
        ),
        // 전체 보기면 목록이 아래로 미끄러져 내려간다
        AnimatedBuilder(
          animation: _fullT,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, _vh * _sheetFrac * 1.1 * _fullT.value),
            child: Opacity(opacity: (1 - _fullT.value * 1.4).clamp(0.0, 1.0), child: child),
          ),
          child: IgnorePointer(
            ignoring: _full,
            child: DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: _sheetFrac,
              minChildSize: _sheetFrac,
              maxChildSize: 1 - (widget.topInset + 8) / math.max(1, _vh),
              snap: true,
              builder: (context, scroll) => _List(
                scroll: scroll,
                items: ordered,
                surface: surface,
                look: look,
                bottomInset: widget.bottomInset,
                onTap: (it) {
                  final s = stops.where((s) => s.item.id == it.id).firstOrNull;
                  if (s != null && mapboxEnabled) {
                    _focus(s);
                  } else {
                    _open(it);
                  }
                },
                onThumb: _open,
                onFitAll: stops.isEmpty || !mapboxEnabled ? null : () => _setFull(true),
                onReplay: stops.isEmpty || !allItemsDone(store.items) ? null : () => Navigator.of(context).push(journeyCinematicRoute(store: store, appDark: look.appDark)),
              ),
            ),
          ),
        ),
        // 전체 보기에서 돌아가기: 머리글 아래 오른쪽 유리 구슬
        Positioned(
          // 세로 위치는 여행 제목과 같은 줄(콜라주 꾸미기의 완료 단추와 같은 계산)
          top: math.max(MediaQuery.paddingOf(context).top, widget.topInset - MediaQuery.textScalerOf(context).scale(32) * 1.15 / 2 - 22),
          right: 16,
          child: IgnorePointer(
            ignoring: !_full,
            child: FadeTransition(
              opacity: _fullT,
              child: ScaleTransition(
                scale: Tween(begin: .6, end: 1.0).animate(_fullT),
                child: Tooltip(
                  message: tr('일정 보기', 'Show plans'),
                  child: LiquidGlassContainer(
                    radius: 22,
                    dark: look.dark,
                    tintOpacity: .3,
                    pressDepth: .08,
                    onTap: () => _setFull(false),
                    child: SizedBox(width: 44, height: 44, child: Center(child: LineIcon(LineIcons.collapse, size: 20, color: look.panelInk))),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]);
    });
  }
}

/// 지도 아래 목록: 위 가장자리는 지도에 스며들듯 흐려지고, 그 아래로 날짜별 일정
class _List extends StatelessWidget {
  const _List({
    required this.scroll,
    required this.items,
    required this.surface,
    required this.look,
    required this.bottomInset,
    required this.onTap,
    required this.onThumb,
    required this.onFitAll,
    required this.onReplay,
  });
  final ScrollController scroll;
  final List<TripItem> items;
  final Color surface;
  final TripLook look;
  final double bottomInset;
  final ValueChanged<TripItem> onTap, onThumb;
  final VoidCallback? onFitAll, onReplay;

  @override
  Widget build(BuildContext context) {
    final days = <String>[];
    for (final it in items) {
      if (days.isEmpty || days.last != it.day) days.add(it.day);
    }
    final first = days.isEmpty ? null : DateTime.tryParse(days.first);
    final rows = <Widget>[];
    for (final d in days) {
      final dt = DateTime.tryParse(d);
      final n = first == null || dt == null ? days.indexOf(d) + 1 : dt.difference(first).inDays + 1;
      final its = items.where((e) => e.day == d).toList();
      rows.add(Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Text('Day $n', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: look.panelInk, letterSpacing: -.3)),
          const SizedBox(width: 10),
          Text('${d.substring(5, 7)}.${d.substring(8, 10)}', style: TextStyle(fontSize: 14, color: look.panelInk2, fontFeatures: const [ui.FontFeature.tabularFigures()])),
        ]),
      ));
      for (final it in its) {
        rows.add(_Row(item: it, look: look, onTap: () => onTap(it), onThumb: () => onThumb(it)));
      }
    }
    if (rows.isEmpty) {
      rows.add(Padding(
        padding: const EdgeInsets.all(32),
        child: Text(tr('일정을 넣으면 여기에 여정이 그려져요', 'Add plans to draw your journey here'), textAlign: TextAlign.center, style: TextStyle(color: look.panelInk2, fontSize: 15)),
      ));
    }

    // 유리판: 뒤 지도가 흐려진 채 아주 옅게 비친다(윗변은 둥글게, 안쪽 위 빛줄과 머리카락 테두리)
    const r = BorderRadius.vertical(top: Radius.circular(30));
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: glassFilter(34, saturate: 1.4),
        child: CustomPaint(
          foregroundPainter: GlassEdgePainter(
            radius: 30,
            ring: look.dark ? Colors.white.withValues(alpha: .12) : Colors.white.withValues(alpha: .9),
            ringWidth: .8,
            highlight: Colors.white.withValues(alpha: look.dark ? .1 : .9),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: r, color: surface.withValues(alpha: look.dark ? .5 : .55)),
            child: _content(rows),
          ),
        ),
      ),
    );
  }

  Widget _content(List<Widget> rows) {
    // 올려 끌면 목록이 시트 위 가장자리에서 흐려지며 사라진다(머리글 밑으로 비치지 않게)
    return ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xFF000000)],
        ).createShader(Rect.fromLTWH(0, 0, r.width, 40)),
        child: ListView(
          controller: scroll,
          padding: EdgeInsets.only(top: 34, bottom: bottomInset + 24),
          children: [
            if (onFitAll != null || onReplay != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (onReplay != null) _chip(LineIcons.play, tr('여정 다시 보기', 'Replay journey'), onReplay!),
                  if (onReplay != null && onFitAll != null) const SizedBox(width: 8),
                  if (onFitAll != null) _iconChip(LineIcons.expand, tr('지도 크게 보기', 'Full map'), onFitAll!),
                ]),
              ),
            ...rows,
          ],
        ),
    );
  }

  /// 글자 없이 아이콘만 있는 둥근 단추
  Widget _iconChip(LineIconData icon, String label, VoidCallback onTap) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: look.dark ? Colors.white.withValues(alpha: .12) : Colors.white,
                shape: BoxShape.circle,
                boxShadow: look.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 10, offset: const Offset(0, 2))],
              ),
              child: Center(child: LineIcon(icon, size: 17, color: look.panelInk)),
            ),
          ),
        ),
      );

  Widget _chip(LineIconData icon, String label, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: look.dark ? Colors.white.withValues(alpha: .12) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: look.dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 10, offset: const Offset(0, 2))],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            LineIcon(icon, size: 16, color: look.panelInk),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.panelInk)),
          ]),
        ),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.look, required this.onTap, required this.onThumb});
  final TripItem item;
  final TripLook look;
  final VoidCallback onTap, onThumb;

  @override
  Widget build(BuildContext context) {
    final media = item.card?.media.firstOrNull;
    final sub = [
      if (item.time.isNotEmpty) item.time,
      if ((item.placeInfo?.name ?? item.place).trim().isNotEmpty) item.placeInfo?.name ?? item.place,
    ].join(' · ');
    final line = look.dark ? Colors.white.withValues(alpha: .14) : Colors.black.withValues(alpha: .08);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 20, 6),
        child: IntrinsicHeight(
          child: Row(children: [
            GestureDetector(
              onTap: media == null ? onTap : onThumb,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: look.dark ? .3 : .12), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                padding: const EdgeInsets.all(3),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: media == null
                      ? ColoredBox(
                          color: const Color(0xFFF0F0F3),
                          child: Center(child: LineIcon(item.placeInfo == null ? LineIcons.pin : LineIcons.pinBig, size: item.placeInfo == null ? 12 : 20, color: TripLook.ink3)),
                        )
                      : Hero(tag: 'journey-${item.id}-0', child: MediaView(media, still: true)),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Container(width: 1, color: line),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(item.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, color: look.panelInk, height: 1.25)),
                  if (sub.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: look.panelInk2)),
                  ],
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// 지도 키가 없을 때(개발 중) 지도 자리
class _NoMap extends StatelessWidget {
  const _NoMap({required this.topInset});
  final double topInset;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return Padding(
      padding: EdgeInsets.only(top: topInset),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('지도를 불러올 수 없어요', 'Map is unavailable'), style: TextStyle(color: look.onBgSoft, fontSize: 14)),
          // 토큰 없이 만든 빌드라는 것을 알려 준다. 키를 넣는 방법: README "새 환경에서 키 넣기"
          const SizedBox(height: 6),
          Text(tr('지도 키 없이 만든 앱이에요', 'This build has no map key'), style: TextStyle(color: look.onBgSoft.withValues(alpha: 0.7), fontSize: 12)),
        ]),
      ),
    );
  }
}

/// 지도 가장자리를 바탕색으로 부드럽게 덮는 비네트. 가운데는 그대로, 모서리로 갈수록 바탕색.
/// 지도(플랫폼 뷰)에는 BackdropFilter 흐림이 먹지 않아서 색 페이드로 흐린 듯 보이게 한다.
class MapVignette extends StatelessWidget {
  const MapVignette({super.key, required this.color, this.strength = 1});
  final Color color;

  /// 0~1: 클수록 가장자리를 많이 덮는다
  final double strength;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: strength),
      duration: const Duration(milliseconds: 600),
      builder: (context, k, _) => CustomPaint(painter: _VignettePainter(color, k)),
    );
  }
}

class _VignettePainter extends CustomPainter {
  _VignettePainter(this.color, this.k);
  final Color color;
  final double k;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    // 가로세로 비율이 달라도 모서리까지 고르게: 타원 모양 방사형
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(1, size.height / size.width);
    final rad = size.width * .78;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0), color.withValues(alpha: 0), color.withValues(alpha: .55 * k), color.withValues(alpha: .92 * k)],
        stops: [0, .62 + .1 * (1 - k), .86, 1],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: rad));
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: size.width * 2, height: size.width * 2), paint);
    canvas.restore();
    // 좌우 끝은 조금 더 확실히 사라지게
    final side = Paint()
      ..shader = LinearGradient(colors: [color.withValues(alpha: .7 * k), color.withValues(alpha: 0), color.withValues(alpha: 0), color.withValues(alpha: .7 * k)], stops: const [0, .08, .92, 1])
          .createShader(r);
    canvas.drawRect(r, side);
  }

  @override
  bool shouldRepaint(_VignettePainter old) => old.color != color || old.k != k;
}

// ── 엽서 핀 그림 ───────────────────────────────────────

/// 핀에 그릴 사진이 있는 엽서인지(영상만 있으면 없다)
bool hasPinPhoto(Postcard card) => card.media.any((m) => !m.isVideo);

/// 엽서의 첫 사진을 흰 테두리·그림자를 두른 둥근 사각형 핀으로 그린다(PNG, 기기 픽셀 크기).
/// 사진이 영상뿐이면 연회색 판에 엽서 장수를 쓴다.
Future<Uint8List> postcardPinImage(Postcard card, {required double dpr, int count = 1}) async {
  final photo = card.media.where((m) => !m.isVideo).firstOrNull;
  ui.Image? img;
  if (photo != null) {
    try {
      final bytes = photo.isAsset ? (await rootBundle.load(photo.path)).buffer.asUint8List() : await File(MediaFiles.instance.resolve(photo.path)).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: (_pinSide * dpr * (photo.aspect >= 1 ? photo.aspect : 1)).round());
      img = (await codec.getNextFrame()).image;
    } catch (_) {
      img = null;
    }
  }
  const shadowPad = 12.0;
  const side = _pinSide + shadowPad * 2;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)..scale(dpr);
  final outer = RRect.fromRectAndRadius(const Rect.fromLTWH(shadowPad, shadowPad, _pinSide, _pinSide), const Radius.circular(_pinSide * .37));
  c.drawRRect(
      outer.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
  c.drawRRect(outer, Paint()..color = Colors.white);
  final inner = outer.deflate(3);
  c.save();
  c.clipRRect(inner);
  if (img != null) {
    final src = _cover(Size(img.width.toDouble(), img.height.toDouble()), inner.outerRect.size);
    c.drawImageRect(img, src, inner.outerRect, Paint()..filterQuality = FilterQuality.medium);
  } else {
    c.drawRect(inner.outerRect, Paint()..color = const Color(0xFFF0F0F3));
    final tp = TextPainter(
      text: TextSpan(text: '${card.media.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: TripLook.ink3)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, inner.outerRect.center - Offset(tp.width / 2, tp.height / 2));
  }
  c.restore();
  // 합쳐진 핀: 오른쪽 위에 엽서 수
  if (count > 1) {
    final center = Offset(shadowPad + _pinSide - 3, shadowPad + 3);
    c.drawCircle(center, 10.5, Paint()..color = Colors.white);
    c.drawCircle(center, 9, Paint()..color = const Color(0xFF1D1D1F));
    final tp = TextPainter(
      text: TextSpan(text: '$count', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }
  final pic = rec.endRecording();
  final out = await pic.toImage((side * dpr).round(), (side * dpr).round());
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  img?.dispose();
  out.dispose();
  return png!.buffer.asUint8List();
}

/// [src] 그림에서 [dst] 비율로 가운데를 잘라낼 영역(BoxFit.cover)
Rect _cover(Size src, Size dst) {
  final s = math.max(dst.width / src.width, dst.height / src.height);
  final w = dst.width / s, h = dst.height / s;
  return Rect.fromLTWH((src.width - w) / 2, (src.height - h) / 2, w, h);
}
