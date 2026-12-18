
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';

import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../../services/world.dart';
import '../../widgets/glass.dart';
import '../../widgets/media_view.dart';
import '../../widgets/stamp.dart';
import '../schedule/editor_page.dart' show editorCurve;
import 'trip_route.dart';
import '../../widgets/motion.dart';

/// 홈의 여행 폴더 하나: 흰 폴더 뒤판에 그 여행 사진이 꽂혀 위로 삐져나오고,
/// 반투명 앞판에는 국기, 우표(클립), 여행 기간이 붙는다. 아래에 여행 이름과 엽서 장수.
///
/// 누르면 앞판이 살짝 앞으로 젖혀지고 사진이 튀어 오른 뒤 [onOpen]으로 여행을 연다.
///
/// 꽂힌 사진이 바뀌면(엽서 배경 여행에서 보던 엽서가 첫 자리로) 바뀐 사진은 폴더 안에서 올라오고,
/// 빠지는 사진은 폴더 안으로 내려가며, 남는 사진은 살짝 들렸다가 새 자리로 옮겨 꽂힌다.
class TripFolder extends StatefulWidget {
  const TripFolder({super.key, required this.summary, required this.folderKey, required this.onOpen, this.hidden = false, this.badge, this.onLongPress});
  final TripSummary summary;
  final GlobalKey folderKey;
  final VoidCallback onOpen;
  final bool hidden;

  /// 폴더 오른쪽 아래에 붙는 표시(공유 폴더: 함께 쓰는 사람)
  final Widget? badge;

  /// 길게 누르기(공유 폴더 설정)
  final VoidCallback? onLongPress;

  @override
  State<TripFolder> createState() => _TripFolderState();
}

/// 사진이 꽂힌 자리와, 폴더를 열 때 튀어 오르는 정도(시안의 SPOTS)
typedef _Spot = ({double l, double t, double w, double r, double up, double rp});

const List<_Spot> _spots = [
  (l: .03, t: .14, w: .34, r: -3.0, up: -34.0, rp: -12.0),
  (l: .29, t: .05, w: .37, r: 3.0, up: -50.0, rp: 0.0),
  (l: .53, t: .13, w: .40, r: -4.0, up: -36.0, rp: 12.0),
];

_Spot _lerpSpot(_Spot a, _Spot b, double t) {
  double l(double x, double y) => x + (y - x) * t;
  return (l: l(a.l, b.l), t: l(a.t, b.t), w: l(a.w, b.w), r: l(a.r, b.r), up: l(a.up, b.up), rp: l(a.rp, b.rp));
}

/// 사진 자리 바꾸기에 걸리는 시간
const folderSwapDuration = Duration(milliseconds: 680);

class _TripFolderState extends State<TripFolder> with TickerProviderStateMixin {
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 330), reverseDuration: const Duration(milliseconds: 420))
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed) _startSwap();
    });
  late final _swap = AnimationController(vsync: this, duration: folderSwapDuration, value: 1);

  /// 지금 꽂혀 보이는 사진, 바꾸기 전 사진(바뀌는 동안만), 폴더가 다시 보이면 바꿀 사진
  late List<MediaItem> _photos = widget.summary.photos;
  List<MediaItem>? _from;
  List<MediaItem>? _next;

  @override
  void dispose() {
    _pop.dispose();
    _swap.dispose();
    super.dispose();
  }

  static bool _same(List<MediaItem> a, List<MediaItem> b) => a.length == b.length && [for (var i = 0; i < a.length; i++) a[i].path == b[i].path].every((x) => x);

  /// 폴더가 보이고 사진이 제자리에 떨어진 다음에 바꾼다(여행에서 돌아오는 길이면 떨어진 뒤에)
  void _startSwap() {
    final next = _next;
    if (next == null || widget.hidden || _pop.value > 0 || !mounted) return;
    _next = null;
    setState(() {
      _from = _photos;
      _photos = next;
    });
    _swap.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _from = null);
    });
  }

  Future<void> _tap() async {
    if (_pop.isAnimating) return;
    // 모션 줄이기면 사진이 튀어 오르지 않고 바로 연다
    if (Motion.reduce) return widget.onOpen();
    await _pop.forward(from: 0);
    widget.onOpen();
    await Future<void>.delayed(tripOpenDuration);
    if (mounted) _pop.value = 0;
  }

  /// 여행에서 돌아오면 사진이 폴더로 다시 떨어진다
  void drop() {
    if (Motion.reduce) return;
    _pop.value = 1;
    _pop.reverse();
  }

  @override
  void didUpdateWidget(TripFolder old) {
    super.didUpdateWidget(old);
    final next = widget.summary.photos;
    if (!_same(_next ?? _photos, next)) {
      if (_photos.isEmpty || next.isEmpty) {
        // 빈 폴더가 처음 채워지거나 비는 경우는 그냥 바꾼다
        _photos = next;
        _next = null;
      } else {
        _next = next;
      }
    }
    if (old.hidden && !widget.hidden) {
      drop();
    } else {
      _startSwap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: tr('${s.trip.title} 여행, ${s.postcardCount > 0 ? '엽서 ${s.postcardCount}장' : '일정 ${s.itemCount}개'}', '${s.trip.title} trip, ${s.postcardCount > 0 ? plural(s.postcardCount, 'postcard') : plural(s.itemCount, 'plan')}'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        onLongPress: widget.onLongPress,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(clipBehavior: Clip.none, children: [
          AspectRatio(
            aspectRatio: 503 / 425,
            child: AnimatedOpacity(
              opacity: widget.hidden ? 0 : 1,
              duration: widget.hidden ? Duration.zero : const Duration(milliseconds: 120),
              child: AnimatedBuilder(
                animation: Listenable.merge([_pop, _swap]),
                builder: (context, _) => _FolderArt(
                  key: widget.folderKey,
                  summary: s,
                  photos: _photos,
                  from: _from,
                  swap: editorCurve.transform(_swap.value),
                  pop: editorCurve.transform(_pop.value),
                  dark: c.dark,
                ),
              ),
            ),
          ),
          if (widget.badge != null && !widget.hidden)
            Positioned(
              right: 6,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 3, 9, 3),
                decoration: BoxDecoration(
                  color: c.dark ? const Color(0xFF2A2A30).withValues(alpha: .92) : Colors.white.withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: widget.badge,
              ),
            ),
          ]),
          const SizedBox(height: 16),
          TripTitle(
            tripId: s.trip.id,
            title: s.trip.title,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -.2, color: c.ink),
          ),
          const SizedBox(height: 3),
          Text(
            s.postcardCount > 0 ? tr('엽서 ${s.postcardCount}장', plural(s.postcardCount, 'postcard')) : tr('일정 ${s.itemCount}개', plural(s.itemCount, 'plan')),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: c.ink2, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ]),
      ),
    );
  }
}

class _FolderArt extends StatelessWidget {
  const _FolderArt({super.key, required this.summary, required this.photos, this.from, this.swap = 1, required this.pop, required this.dark});
  final TripSummary summary;
  final List<MediaItem> photos;

  /// 자리를 바꾸는 중이면 바꾸기 전 사진들과 진행도(0 → 1)
  final List<MediaItem>? from;
  final double swap;
  final double pop;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final frontTop = h * .30;
      return Stack(clipBehavior: Clip.none, children: [
        // 뒤판: 왼쪽 손잡이 탭이 부드러운 곡선으로 판에 이어지는 한 덩어리
        Positioned.fill(child: CustomPaint(painter: _FolderBackPainter(dark: dark))),
        // 꽂힌 사진들. 보던 엽서(첫 자리)는 맨 위에 꽂힌다.
        for (final p in _layers(h)) _photo(p, w, h),
        if (photos.isEmpty)
          Positioned(
            left: w * .12,
            right: w * .30,
            top: h * .16,
            height: h * .3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.white.withValues(alpha: dark ? .1 : .6),
              ),
              child: CustomPaint(painter: _DashedRect(color: dark ? Colors.white.withValues(alpha: .28) : const Color(0xFFC7C7CC))),
            ),
          ),
        // 앞판(아크릴): 열 때 살짝 앞으로 젖혀진다
        Positioned(
          left: 0,
          right: 0,
          top: frontTop,
          bottom: 0,
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 1 / 700)
              ..rotateX(-.31 * pop)
              ..translateByDouble(0.0, 3 * pop, 0, 1),
            child: _Front(summary: s, dark: dark),
          ),
        ),
      ]);
    });
  }

  /// 그릴 사진들(아래에 깔리는 것부터). 바꾸는 중이면 빠지는 사진도 함께.
  List<_Placed> _layers(double h) {
    final prev = from;
    final t = swap;
    final out = <_Placed>[];
    if (prev != null) {
      // 빠지는 사진: 폴더 안으로 내려가며 흐려진다
      for (var j = 0; j < prev.length; j++) {
        if (photos.any((m) => m.path == prev[j].path)) continue;
        out.add((media: prev[j], slot: j, spot: _spots[j], dy: h * .38 * t, opacity: 1 - const Interval(.2, .9).transform(t), pop: 0));
      }
    }
    final placed = <_Placed>[];
    for (var k = 0; k < photos.length; k++) {
      final m = photos[k];
      final j = prev?.indexWhere((x) => x.path == m.path) ?? k;
      if (prev != null && j < 0) {
        // 새로 꽂히는 사진: 폴더 안에서 쑥 올라와 살짝 넘쳤다가 자리 잡는다
        placed.add((media: m, slot: k, spot: _spots[k], dy: h * .42 * (1 - t), opacity: const Interval(0, .35).transform(t), pop: pop));
      } else if (j != k) {
        // 자리를 옮기는 사진: 들렸다가 새 자리로
        placed.add((media: m, slot: k, spot: _lerpSpot(_spots[j], _spots[k], t), dy: -h * .1 * math.sin(math.pi * t), opacity: 1, pop: pop));
      } else {
        placed.add((media: m, slot: k, spot: _spots[k], dy: 0, opacity: 1, pop: pop));
      }
    }
    final top = placed.where((p) => p.media.path == summary.focusPath).toList();
    return [...out, ...placed.where((p) => !top.contains(p)), ...top];
  }

  Widget _photo(_Placed p, double w, double h) {
    final sp = p.spot;
    final pw = w * sp.w, ph = pw / 1.5;
    final delay = p.slot * .15;
    final t = ((p.pop - delay) / (1 - delay)).clamp(0.0, 1.0);
    return Positioned(
      key: ValueKey(p.media.path),
      left: w * sp.l,
      top: h * sp.t,
      width: pw,
      height: ph,
      child: Opacity(
        opacity: p.opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, sp.up * t + p.dy),
          child: Transform.rotate(
            angle: (sp.r + (sp.rp - sp.r) * t) * math.pi / 180,
            child: Transform.scale(
              scale: 1 + .28 * t,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFDDDDDD),
                  border: Border.all(color: dark ? Colors.white.withValues(alpha: .85) : Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .45), blurRadius: 14, offset: const Offset(0, 6), spreadRadius: -8)],
                ),
                child: ClipRRect(borderRadius: BorderRadius.circular(3), child: MediaView(p.media, still: true)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef _Placed = ({MediaItem media, int slot, _Spot spot, double dy, double opacity, double pop});

class _Front extends StatelessWidget {
  const _Front({required this.summary, required this.dark});
  final TripSummary summary;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final r = BorderRadius.circular(20);
    final c = AppColors(dark);
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      return Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: CustomPaint(
            // 시안: 위로 번지는 그림자(앞판이 사진 위에 떠 보이게) + 아래 그림자.
            // CSS 그림자처럼 판 바깥에만 그린다(반투명 판 아래로 비치지 않게).
            // 다크 모드에서는 시안처럼 바깥 그림자 없이 얇은 테두리만
            painter: dark
                ? null
                : OuterShadowPainter(radius: 20, shadows: [
                    BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 18, offset: const Offset(0, -8), spreadRadius: -12),
                    BoxShadow(color: Colors.black.withValues(alpha: .4), blurRadius: 30, offset: const Offset(0, 18), spreadRadius: -22),
                  ]),
            child: ClipRRect(
              borderRadius: r,
              child: BackdropFilter(
                // 뒤의 사진이 형태 없이 은은한 색으로만 비치는 짙은 젖빛 유리
                filter: glassFilter(18, saturate: 1.15),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: r,
                    border: Border.all(color: dark ? Colors.white.withValues(alpha: .16) : Colors.white.withValues(alpha: .9), width: .5),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .45, 1],
                      colors: dark
                          ? [Colors.white.withValues(alpha: .12), Colors.white.withValues(alpha: .07), Colors.white.withValues(alpha: .04)]
                          : [const Color(0xFFF6F6F8).withValues(alpha: .62), Colors.white.withValues(alpha: .84), const Color(0xFFF3F3F5).withValues(alpha: .9)],
                    ),
                  ),
                  // 윗면의 흰 빛 한 줄
                  child: Align(alignment: Alignment.topCenter, child: Container(height: 1, margin: const EdgeInsets.symmetric(horizontal: 14), color: Colors.white.withValues(alpha: dark ? .14 : 1))),
                ),
              ),
            ),
          ),
        ),
        if (s.trip.countries.isNotEmpty)
          Positioned(
            left: w * .09,
            top: h * .12,
            child: FolderFlags(countries: s.trip.countries, height: w * .13 / 1.5, dark: dark),
          ),
        if (s.range != null)
          Positioned(
            left: w * .07,
            bottom: h * .09,
            child: Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 9),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .045), borderRadius: BorderRadius.circular(12)),
              child: Text(s.range!, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: c.ink2, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
          ),
        // 우표 + 클립
        Positioned(
          right: w * .06,
          top: -h * .095,
          child: Transform.rotate(
            angle: 9 * 3.14159 / 180,
            child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
              StampView(trip: s.trip, width: w * .23 * .95, visit: s.stampVisit),
              const Positioned(top: -15, child: PaperClip(height: 30)),
            ]),
          ),
        ),
      ]);
    });
  }
}

/// 폴더 뒤판: 왼쪽 위 손잡이 탭(0 ~ 탭 끝)이 S자 곡선으로 내려와 판 윗변(높이의 9%)에 이어진다.
class _FolderBackPainter extends CustomPainter {
  const _FolderBackPainter({required this.dark});
  final bool dark;

  static Path shape(Size size) {
    final w = size.width, h = size.height;
    const r = 20.0, tr = 16.0;
    final b = h * .09;
    final tabEnd = w * .33, curveEnd = w * .43;
    final mid = (tabEnd + curveEnd) / 2;
    return Path()
      ..moveTo(0, tr)
      ..quadraticBezierTo(0, 0, tr, 0)
      ..lineTo(tabEnd, 0)
      ..cubicTo(mid, 0, mid, b, curveEnd, b)
      ..lineTo(w - r, b)
      ..quadraticBezierTo(w, b, w, b + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = shape(size);
    final rect = Offset.zero & size;
    if (!dark) {
      canvas.drawPath(
          path.shift(const Offset(0, 10)),
          Paint()
            ..color = Colors.black.withValues(alpha: .10)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    }
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark ? [Colors.white.withValues(alpha: .09), Colors.white.withValues(alpha: .03)] : const [Color(0xFFFDFDFE), Color(0xFFECECEF)],
          ).createShader(rect));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .5
          ..color = dark ? Colors.white.withValues(alpha: .14) : Colors.black.withValues(alpha: .06));
  }

  @override
  bool shouldRepaint(_FolderBackPainter old) => old.dark != dark;
}

class _DashedRect extends CustomPainter {
  _DashedRect({required this.color, this.radius = 8});
  final Color color;
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, d + 5), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRect old) => old.color != color;
}

/// 새 여행 칸: 점선 테두리 + 가운데 +
class NewTripTile extends StatelessWidget {
  const NewTripTile({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      label: tr('새 여행 만들기', 'New trip'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(
            aspectRatio: 503 / 425,
            child: CustomPaint(
              painter: _DashedRect(radius: 22, color: c.dark ? Colors.white.withValues(alpha: .28) : const Color(0xFFC7C7CC)),
              child: Center(
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .05)),
                  child: Icon(Icons.add_rounded, color: c.ink, size: 22),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(tr('새 여행', 'New trip'), textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: c.ink)),
        ]),
      ),
    );
  }
}

/// 폴더 앞판의 여행 나라 국기들: 한 줄에 3개, 2줄까지. 7개국 이상이면 마지막 자리에 반투명 '…' 칸.
class FolderFlags extends StatelessWidget {
  const FolderFlags({super.key, required this.countries, required this.height, this.dark = false});
  final List<String> countries;
  final double height;
  final bool dark;

  static const perRow = 3, maxRows = 2;

  /// 보여줄 국기들과 '더 있음' 표시 여부
  static (List<String>, bool) layout(List<String> countries) {
    const max = perRow * maxRows;
    if (countries.length <= max) return (countries, false);
    return (countries.take(max - 1).toList(), true);
  }

  @override
  Widget build(BuildContext context) {
    final (flags, more) = layout(countries);
    final gap = height * .3 * 1.05;
    final fw = height * 4 / 3;
    final shadow = [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 3, offset: const Offset(0, 1))];
    final cells = <Widget>[
      for (final c in flags) DecoratedBox(decoration: BoxDecoration(boxShadow: shadow), child: FlagImage(c, height: height)),
      if (more)
        // 국기 자리만 한 반투명 둥근 칸에 '…'
        Container(
          key: const ValueKey('more-flags'),
          width: fw,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(height * .32), color: (dark ? Colors.white : Colors.black).withValues(alpha: dark ? .16 : .1)),
          child: Icon(Icons.more_horiz_rounded, size: height * .8, color: (dark ? Colors.white : Colors.black).withValues(alpha: .55)),
        ),
    ];
    return SizedBox(
      width: fw * perRow + gap * (perRow - 1),
      child: Wrap(spacing: gap, runSpacing: gap, children: cells),
    );
  }
}
