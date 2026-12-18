import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../state/trip_store.dart';
import '../../widgets/glass.dart';
import '../../widgets/look.dart';
import '../../widgets/time_pill.dart';
import '../../widgets/motion.dart';

/// 편집 창이 열릴 때 휠이 비켜나는 곡선(시안의 --ease)
const editorPartCurve = Cubic(.32, .72, 0, 1);

/// 하루 일정이 오른쪽 큰 원호를 따라 다이얼처럼 도는 휠.
/// 선택된 일정은 화면 세로 가운데에서 반듯하고, 멀어질수록 원호 각도대로 기울며 흐려진다.
class CurvedWheel extends StatefulWidget {
  const CurvedWheel({
    super.key,
    required this.items,
    required this.initialIndex,
    required this.onOpen,
    this.focusId,
    this.parting,
    this.partId,
  });
  final List<TripItem> items;
  final int initialIndex;
  final String? focusId; // 편집 후 돌아올 일정
  /// 선택된 카드를 열 때 휠의 화면 윗변과 카드의 화면 윗변을 함께 넘긴다
  final void Function(TripItem item, double wheelTop, double cardTop) onOpen;
  /// 편집 창이 열리는 정도(0~1). [partId] 말고 다른 일정은 위아래로 비켜나며 사라진다.
  final Animation<double>? parting;
  final String? partId;

  @override
  State<CurvedWheel> createState() => _CurvedWheelState();
}

class _CurvedWheelState extends State<CurvedWheel> with SingleTickerProviderStateMixin {
  static const r = 560.0, arcInset = 64.0, anchorGap = 16.0, pillW = 66.0, pillH = 46.0, rowGap = 12.0, gap = 30.0, _border = 2.0;
  static const textStyle = TextStyle(fontSize: 15, height: 1.45);
  static const placeStyle = TextStyle(fontSize: 12.5, height: 1.3);

  late final AnimationController _anim = AnimationController.unbounded(vsync: this)
    ..addListener(() {
      if (_anim.value != _offset) setState(() => _offset = _anim.value);
    });
  double _offset = 0;
  List<double> _centers = [];
  List<Size> _cards = [];
  String _sig = '';
  bool _placed = false;
  double _globalTop = 180;
  Timer? _wheelTimer;
  final _boxKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.parting?.addListener(_onPart);
  }

  void _onPart() => setState(() {});

  @override
  void didUpdateWidget(CurvedWheel old) {
    super.didUpdateWidget(old);
    if (widget.focusId != null && widget.focusId != old.focusId) _placed = false;
    if (old.parting != widget.parting) {
      old.parting?.removeListener(_onPart);
      widget.parting?.addListener(_onPart);
    }
  }

  @override
  void dispose() {
    widget.parting?.removeListener(_onPart);
    _anim.dispose();
    _wheelTimer?.cancel();
    super.dispose();
  }

  void _measure(double width, TextStyle base, TextScaler scaler) {
    final sig = '$width|$base|$scaler|${widget.items.map((e) => '${e.id}${e.text}${e.place}${e.time}').join(',')}';
    if (sig == _sig) return;
    _sig = sig;
    final cardMax = math.max(60.0, width - arcInset - anchorGap - pillW - rowGap - 20);
    final ts = base.merge(textStyle), ps = base.merge(placeStyle);
    _cards = [];
    _centers = [];
    double y = 0;
    for (var i = 0; i < widget.items.length; i++) {
      final it = widget.items[i];
      final tp = TextPainter(text: TextSpan(text: it.text, style: ts), textDirection: TextDirection.ltr, textScaler: scaler)..layout(maxWidth: cardMax - 28 - _border);
      // 선택 카드의 Glass 테두리(0.8px × 2)만큼 여유를 둔다
      var w = tp.width.ceilToDouble() + 28 + _border, h = tp.height.ceilToDouble() + 20 + _border;
      if (it.place.isNotEmpty) {
        final pp = TextPainter(text: TextSpan(text: it.place, style: ps), textDirection: TextDirection.ltr, textScaler: scaler, maxLines: 1, ellipsis: '…')..layout(maxWidth: cardMax - 44 - _border);
        w = math.max(w, pp.width.ceilToDouble() + 44 + _border);
        h += pp.height.ceilToDouble() + 5;
      }
      final size = Size(math.min(cardMax, w), math.max(pillH, h));
      if (i > 0) y += _cards[i - 1].height / 2 + gap + size.height / 2;
      _cards.add(size);
      _centers.add(y);
    }
    _placed = false;
  }

  void _place() {
    if (_placed || _centers.isEmpty) return;
    var i = widget.initialIndex;
    if (widget.focusId != null) {
      final k = widget.items.indexWhere((e) => e.id == widget.focusId);
      if (k >= 0) i = k;
    }
    _offset = _centers[i.clamp(0, _centers.length - 1)];
    _anim.value = _offset;
    _placed = true;
  }

  int get _nearest {
    var best = 0;
    var bd = double.infinity;
    for (var i = 0; i < _centers.length; i++) {
      final d = (_centers[i] - _offset).abs();
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return best;
  }

  double get _min => _centers.isEmpty ? 0 : _centers.first;
  double get _max => _centers.isEmpty ? 0 : _centers.last;

  void _animateTo(double target, {int? ms}) {
    _anim.stop();
    _anim.value = _offset;
    final d = (target - _offset).abs();
    _anim.animateTo(target, duration: Duration(milliseconds: ms ?? (280 + d * .5).clamp(280, 720).round()), curve: Curves.easeOutCubic);
  }

  void _snap([double velocity = 0]) {
    final projected = (_offset + velocity * .24).clamp(_min, _max);
    var best = 0;
    var bd = double.infinity;
    for (var i = 0; i < _centers.length; i++) {
      final d = (_centers[i] - projected).abs();
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    _animateTo(_centers[best]);
  }

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight;
      _measure(w, DefaultTextStyle.of(context).style, MediaQuery.textScalerOf(context));
      _place();
      // 선택된 일정을 휴대폰 화면의 세로 가운데에 둔다
      final screenH = MediaQuery.sizeOf(context).height;
      final cy = h < 160 ? h / 2 : (screenH / 2 - _globalTop).clamp(80.0, h - 80);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) return;
        final top = box.localToGlobal(Offset.zero).dy;
        if ((top - _globalTop).abs() > 1 && mounted) setState(() => _globalTop = top);
      });
      final cx = w - arcInset + r;
      final sel = _nearest;
      // 엽서 배경: 고른 일정의 첫 사진, 없으면 그날 사진 있는 첫 일정
      if (widget.items.isNotEmpty) {
        MediaItem? m = widget.items[sel].card?.media.where((x) => !x.isVideo).firstOrNull;
        m ??= widget.items.map((e) => e.card?.media.where((x) => !x.isVideo).firstOrNull).nonNulls.firstOrNull;
        final store = TripScope.maybeRead(context);
        if (store != null && m != null && store.focusMedia.value != m) WidgetsBinding.instance.addPostFrameCallback((_) => store.focusMedia.value = m);
      }
      final part = widget.parting == null ? 0.0 : editorPartCurve.transform(widget.parting!.value);
      final reduce = Motion.of(context); // 모션 줄이기면 비켜나지 않고 흐려지기만 한다
      final partIdx = widget.partId == null ? -1 : widget.items.indexWhere((e) => e.id == widget.partId);

      final children = <Widget>[
        Positioned.fill(
            child: Opacity(
                opacity: 1 - part,
                child: CustomPaint(painter: _ArcPainter(center: Offset(cx, cy), radius: r, color: look.dark ? Colors.white.withValues(alpha: .3) : const Color(0xFFD2D2D7))))),
        Positioned(
            left: w - arcInset - 8,
            top: cy - 6,
            child: Opacity(
                opacity: 1 - part,
                child: Container(width: 36, height: 12, decoration: BoxDecoration(color: look.accent, borderRadius: BorderRadius.circular(6))))),
      ];
      final span = math.max(cy, h - cy);
      for (var i = 0; i < widget.items.length; i++) {
        final dy = _centers[i] - _offset, ad = dy.abs();
        if (cy + dy < -120 || cy + dy > h + 120) continue;
        final th = math.asin((dy / r).clamp(-.98, .98));
        final ax = cx - math.sqrt(math.max(0, r * r - dy * dy));
        final rot = -th * _smooth(0, 90, ad);
        var opacity = 1 - _smooth(span * .15, span * .95, ad) * .95;
        var y = cy + dy;
        // 편집 중에는 다른 일정이 위아래로 비켜난다
        if (partIdx >= 0 && i != partIdx) {
          if (!reduce) y += (_centers[i] < _centers[partIdx] ? -h : h) * .8 * part;
          opacity *= 1 - part;
        }
        // 모션 줄이기면 Hero가 날지 않아 편집 중인 카드가 창 뒤에 남으므로 같이 흐려 감춘다
        if (reduce && i == partIdx) opacity *= 1 - part;
        final card = _cards[i];
        final rowW = card.width + rowGap + pillW, rowH = card.height;
        final m = Matrix4.translationValues(ax - anchorGap, y, 0)
          ..multiply(Matrix4.rotationZ(rot))
          ..multiply(Matrix4.translationValues(-rowW, -rowH / 2, 0));
        children.add(Positioned(
          left: 0,
          top: 0,
          child: Transform(
            transform: m,
            child: Opacity(
              opacity: opacity,
              child: SizedBox(width: rowW, height: rowH, child: _row(widget.items[i], card, i == sel, look)),
            ),
          ),
        ));
      }

      return Listener(
        onPointerSignal: (e) {
          if (e is PointerScrollEvent) {
            _anim.stop();
            setState(() => _offset = (_offset + e.scrollDelta.dy * .7).clamp(_min, _max));
            _wheelTimer?.cancel();
            _wheelTimer = Timer(const Duration(milliseconds: 130), _snap);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) => _anim.stop(),
          onVerticalDragUpdate: (d) => setState(() {
            var o = _offset - d.delta.dy;
            if (o < _min || o > _max) o = _offset - d.delta.dy * .35; // 처음과 끝에서는 버틴다
            _offset = o;
          }),
          onVerticalDragEnd: (d) => _snap(-d.velocity.pixelsPerSecond.dy),
          child: ShaderMask(
            key: _boxKey,
            shaderCallback: (rect) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black, Colors.black, Colors.transparent],
              stops: [0, .12, .84, 1],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            // Transform으로 옮긴 카드는 Stack의 오버플로 판정에 안 잡히므로 직접 잘라야 머리글을 덮지 않는다
            child: ClipRect(child: Stack(children: children)),
          ),
        ),
      );
    });
  }

  /// 편집을 마치고 돌아오는 순간에는 내용(장소 줄 추가 등)이 크기 재기보다 한 프레임 먼저 바뀔 수 있다.
  /// 그 사이에는 넘치는 부분을 잘라 보여주고(오류 없이), 다음 프레임에 새 크기로 맞춰진다.
  static Widget _fitBody(Widget body) => ClipRect(
        child: OverflowBox(alignment: Alignment.centerLeft, minWidth: 0, minHeight: 0, maxHeight: double.infinity, child: body),
      );

  Widget _row(TripItem it, Size card, bool selected, TripLook look) {
    final ink = selected ? (look.dark ? const Color(0xFFF5F5F7) : TripLook.ink) : look.onBgSoft;
    final done = it.done;
    final text = Text(
      it.text,
      style: textStyle.copyWith(
        color: done ? ink.withValues(alpha: .5) : ink,
        decoration: done ? TextDecoration.lineThrough : null,
        decorationColor: ink.withValues(alpha: .6),
      ),
    );
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        text,
        if (it.place.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.place_outlined, size: 13, color: ink.withValues(alpha: .75)),
              const SizedBox(width: 3),
              Flexible(child: Text(it.place, style: placeStyle.copyWith(color: ink.withValues(alpha: .75)), overflow: TextOverflow.ellipsis)),
            ]),
          ),
      ]),
    );
    final cardWidget = SizedBox(
      width: card.width,
      height: card.height,
      child: selected
          ? Glass(radius: 16, opacity: look.dark ? .16 : .62, child: _fitBody(body))
          : _fitBody(body),
    );
    return GestureDetector(
      onTap: () {
        final i = widget.items.indexOf(it);
        if (selected) {
          final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
          final top = box?.localToGlobal(Offset.zero).dy ?? _globalTop;
          final h = box?.size.height ?? 0;
          final cy = h < 160 ? h / 2 : (MediaQuery.sizeOf(context).height / 2 - top).clamp(80.0, h - 80);
          // 선택된 카드는 반듯하게 cy에 놓여 있다
          widget.onOpen(it, top, top + cy + (_centers[i] - _offset) - card.height / 2);
        } else {
          _animateTo(_centers[i]);
        }
      },
      child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
        Hero(tag: 'card-${it.id}', child: Material(type: MaterialType.transparency, child: cardWidget)),
        const SizedBox(width: rowGap),
        Hero(tag: 'pill-${it.id}', flightShuttleBuilder: TripLook.heroShuttle, child: TimePill(time: it.time, selected: selected)),
      ]),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({required this.center, required this.radius, required this.color});
  final Offset center;
  final double radius;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color);
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.center != center || o.color != color;
}
