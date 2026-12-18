import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import '../../l10n/lang.dart';
import '../../widgets/glass.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../services/gallery.dart';
import '../../services/marks.dart';
import '../../services/media_files.dart';
import '../../services/world.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/passport_cover_art.dart';
import '../../widgets/snap_button.dart';

part 'passport_export.dart';

/// 여권 커버. [unsnap]이 0→1이면 스냅 탭(단추 탭)이 옆으로 젖혀지며 아래 스터드가 드러난다.
class PassportCoverView extends StatelessWidget {
  const PassportCoverView({super.key, required this.cover, this.unsnap = 0, this.shadow = true, this.showTab = true});
  final PassportCover cover;
  final double unsnap;
  final bool shadow;

  /// 스냅 탭을 그릴지. 여권을 펼치면 탭은 뒤 커버(아래쪽 장)에 남으므로 넘어가는 커버에는 그리지 않는다.
  final bool showTab;

  static const aspect = 200 / 270;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final t = cover.tab;
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(w * .035),
                boxShadow: shadow && !AppColors.of(context).dark
                    ? [
                        BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: w * .12, offset: Offset(0, w * .07), spreadRadius: -w * .04),
                        BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 3, offset: const Offset(0, 1)),
                      ]
                    : null,
              ),
              child: PassportCoverArt(cover: cover),
            ),
          ),
          if (t != null && showTab) ...[
            // 스터드(단추 아랫부분)
            Positioned(
              left: t.studX / 1024 * w - t.studD * .8 / 200 * w / 2,
              top: t.studY / 1382 * h - t.studD * .8 / 200 * w / 2,
              width: t.studD * .8 / 200 * w,
              height: t.studD * .8 / 200 * w,
              child: Opacity(
                opacity: unsnap.clamp(0.0, 1.0),
                child: SnapStud(metal: t.metal),
              ),
            ),
            // 탭: 오른쪽 끝을 축으로 젖혀진다
            Positioned(
              left: t.left / 1024 * w,
              top: t.top / 1382 * h,
              width: w - t.left / 1024 * w + 1,
              height: (t.bottom - t.top) / 1382 * h,
              child: Transform(
                alignment: Alignment.centerRight,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 1 / 560)
                  ..rotateY(76 * math.pi / 180 * unsnap)
                  ..rotateZ(-4 * math.pi / 180 * unsnap),
                child: DecoratedBox(
                  // 그림자도 탭 모양(왼쪽만 둥근 사각형)을 따른다. 오른쪽은 커버 끝에 붙어 있어 그림자가 없다.
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(t.radius / 200 * w)),
                    boxShadow: unsnap == 0 ? null : [BoxShadow(color: Colors.black.withValues(alpha: .3 + .1 * unsnap), blurRadius: 1.3 + unsnap, offset: Offset(0, .8 + .8 * unsnap))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.horizontal(left: Radius.circular(t.radius / 200 * w)),
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: w,
                      maxWidth: w,
                      minHeight: h,
                      maxHeight: h,
                      child: Transform.translate(
                        offset: Offset(-t.left / 1024 * w, -t.top / 1382 * h),
                        child: SizedBox(width: w, height: h, child: Image.asset(cover.tabAsset, fit: BoxFit.fill)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          // 접히는 쪽(왼쪽) 경첩 그림자와 윗면 광택
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(w * .035),
                  gradient: LinearGradient(colors: [Colors.black.withValues(alpha: .18), Colors.transparent, Colors.transparent, Colors.white.withValues(alpha: .06)], stops: const [0, .06, .7, 1]),
                ),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

/// 나의 여권(시안의 pp-ov를 그대로 옮김).
///
/// 책의 좌표: 책등(spine)이 원점, 오른쪽 장(R)은 0..200, 왼쪽 장(L)은 -200..0, 높이 270(-135..135).
/// 닫혀 있을 때는 R(커버)만 가운데 보이게 왼쪽으로 100 밀어 두고, 커버를 넘기면서
/// 책 전체가 시계 방향으로 90° 돌아 펼친 두 쪽이 위(L)·아래(R)가 된다.
/// 첫 장(커버)은 책등을 축으로 뒤집히고(경첩), 그다음 장들은 시안처럼 세로 띠 24개로 잘라
/// 원기둥에 말리듯(cylinder page curl) 넘어간다. 위로 밀면 다음 장, 아래로 밀면 이전 장.
Future<String?> showPassport(BuildContext context, {Rect? from, VoidCallback? onShown}) => Navigator.of(context).push<String>(PageRouteBuilder(
      opaque: false,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => PassportScreen(from: from, onShown: onShown),
    ));

const _ppW = 200.0, _ppH = 270.0, _ppR = 22.0, _ppN = 24;
const _ppSW = _ppW / _ppN;
const _ease = Cubic(.32, .72, 0, 1);
double _inOut(double t) => t < .5 ? 4 * t * t * t : 1 - math.pow(-2 * t + 2, 3) / 2;

class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key, this.from, this.onShown});

  /// 세계지도 탭의 작은 여권 자리(화면 좌표). 여기서 날아와 커지고, 닫으면 여기로 돌아간다.
  final Rect? from;
  final VoidCallback? onShown;
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> with TickerProviderStateMixin {
  // 펼친 곳: 0 = 닫힌 커버, k = (2k-2, 2k-1)쪽
  int _t = 0;
  int _m = 4; // 마지막 펼침
  // 넘기는 중인 장(없으면 -1)과 진행(0 = 넘기기 전, 1 = 넘긴 뒤)
  int _lf = -1;
  double _p = 0;
  bool _busy = false, _peeked = false;

  // 책 전체의 자리: 화면 가운데에서 (dx, dy), 배율, 회전(도), 책등 기준 가로 이동
  double _dx = 0, _dy = 0, _k = 1, _a = 0, _x = -_ppW / 2;
  double _sc = 1, _so = 1;
  double _ov = 0; // 배경 막 투명도
  double _unsnap = 0;

  late final _tw = AnimationController(vsync: this);
  late final _fly = AnimationController(vsync: this);

  // 도장 찍기(시안의 ppThump): 펼쳐 보인 쪽의 도장이 이번에 처음이면 하나씩 쾅 찍힌다
  final _stamped = <String>{};
  final _thumpIdx = <String, int>{};
  List<MapEntry<String, String>> _stamps = const [];
  late final _thump = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..addListener(() => setState(() {}));
  static const _thumpCurve = Cubic(.2, 1.4, .4, 1);
  Timer? _timer, _peekTimer;

  // 끌기
  Offset? _d0;
  bool _dMoved = false;
  int _dDir = 0;
  double _dP0 = 0, _dV = 0;
  Offset _dLast = Offset.zero;
  Duration _dLastT = Duration.zero;
  final _clock = Stopwatch()..start();

  String? _goTrip, _goTitle;

  Size _stage = Size.zero;
  bool _started = false, _closing = false;

  @override
  void dispose() {
    _tw.dispose();
    _fly.dispose();
    _thump.dispose();
    _timer?.cancel();
    _peekTimer?.cancel();
    super.dispose();
  }

  // ── 펼침 계산 ─────────────────────────────

  static String _fk(int k) => k == 0 ? 'cover' : '${2 * k - 1}';
  static String _bk(int k) => '${2 * k}';

  void _fit(Size s) {
    _sc = (math.min((s.width - 28) / _ppW, (s.height - 20) / _ppH)).clamp(.6, 1.7);
    _so = (math.min((s.width - 40) / _ppH, (s.height - 24) / (_ppW * 2))).clamp(.5, 2.0);
  }

  /// 책 전체 자세: 커버 넘김 진행 p0(0 닫힘 → 1 펼침)
  void _applyBook(double p0) {
    _dx = 0;
    _dy = 0;
    _k = _sc + (_so - _sc) * p0;
    _a = 90 * p0;
    _x = -_ppW / 2 * (1 - p0);
  }

  void _start(Size stage) {
    _started = true;
    _fit(stage);
    // 작은 여권 자리에서 시작
    final from = widget.from;
    final box = context.findRenderObject() as RenderBox?;
    final stageBox = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    double dx0 = 0, dy0 = 0, k0 = _sc;
    if (from != null && box != null && stageBox != null) {
      final c = stageBox.localToGlobal(stage.center(Offset.zero));
      dx0 = from.center.dx - c.dx;
      dy0 = from.center.dy - c.dy;
      k0 = from.width / _ppW;
    }
    _flyTo(from: (dx0, dy0, k0, 0, -_ppW / 2), to: (0, 0, _sc, 0, -_ppW / 2), ms: 750, ovFrom: 0, ovTo: 1, done: () {
      widget.onShown?.call();
      // 스냅 탭이 있으면 먼저 풀고, 커버를 넘긴다
      _unsnapThen(() {
        if (mounted && _t == 0 && !_busy) _step(1);
      });
      _peekTimer = Timer(const Duration(milliseconds: 2900), () {
        if (mounted && !_peeked) _peek();
      });
    });
  }

  void _flyTo({required (double, double, double, double, double) from, required (double, double, double, double, double) to, required int ms, double? ovFrom, double? ovTo, VoidCallback? done}) {
    _fly.stop();
    _fly.duration = Duration(milliseconds: ms);
    void upd() => setState(() {
          final v = _ease.transform(_fly.value);
          double l(double a, double b) => a + (b - a) * v;
          _dx = l(from.$1, to.$1);
          _dy = l(from.$2, to.$2);
          _k = l(from.$3, to.$3);
          _a = l(from.$4, to.$4);
          _x = l(from.$5, to.$5);
          if (ovFrom != null && ovTo != null) _ov = ovFrom + (ovTo - ovFrom) * Curves.easeOut.transform(_fly.value);
        });
    _fly.removeListener(_flyListener);
    _flyListener = upd;
    _fly.addListener(upd);
    _fly.forward(from: 0).whenComplete(() => done?.call());
  }

  VoidCallback _flyListener = () {};

  void _unsnapThen(VoidCallback cb) {
    final cover = coverOf(AppScope.read(context).ppCover);
    if (cover.tab == null) return cb();
    final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    c.addListener(() => setState(() => _unsnap = Curves.easeOutCubic.transform(c.value)));
    c.forward().whenComplete(() {
      c.dispose();
      Timer(const Duration(milliseconds: 100), cb);
    });
  }

  // ── 넘기기 ───────────────────────────────

  void _begin(int i) {
    _lf = i;
    _busy = true;
  }

  void _frame(double p) {
    _p = p;
    if (_lf == 0) _applyBook(p);
  }

  void _end(double p) {
    setState(() {
      _t = p >= .5 ? _lf + 1 : _lf;
      _busy = false;
      _lf = -1;
      _applyBook(_t > 0 ? 1 : 0);
    });
    _markVisible();
  }

  /// 지금 펼친 두 쪽에서 처음 보이는 도장을 찍는다
  void _markVisible() {
    if (_t == 0) return;
    final fresh = <String, int>{};
    for (final pg in [2 * _t - 2, 2 * _t - 1]) {
      if (pg < 2) continue;
      final k = (pg - 2) * 4;
      for (var j = k; j < math.min(k + 4, _stamps.length); j++) {
        if (_stamped.add(_stamps[j].key)) fresh[_stamps[j].key] = j - k;
      }
    }
    if (fresh.isEmpty) return;
    _thumpIdx
      ..clear()
      ..addAll(fresh);
    _thump.forward(from: 0);
  }

  /// 도장의 (투명도, 배율). 아직 펼쳐 보지 않은 도장은 숨긴다(넘기는 중인 장 포함).
  (double, double) _stampLook(String code) {
    if (!_stamped.contains(code)) return (0, 1);
    final i = _thumpIdx[code];
    if (i == null || !_thump.isAnimating) return (1, 1);
    final u = ((_thump.value * 1250 - 300 - i * 140) / 500).clamp(0.0, 1.0);
    if (u <= 0) return (0, 1.55);
    if (u < .55) {
      final e = _thumpCurve.transform(u / .55);
      return (e.clamp(0.0, 1.0), 1.55 + (.95 - 1.55) * e);
    }
    final e = _thumpCurve.transform((u - .55) / .45);
    return (1, .95 + .05 * e);
  }

  void _tween(double from, double to, int ms, VoidCallback done) {
    _tw.stop();
    _tw.duration = Duration(milliseconds: ms);
    void upd() => setState(() => _frame(from + (to - from) * _inOut(_tw.value)));
    _tw.removeListener(_twListener);
    _twListener = upd;
    _tw.addListener(upd);
    _tw.forward(from: 0).whenComplete(done);
  }

  VoidCallback _twListener = () {};

  void _step(int dir) {
    if (_busy) return;
    _peeked = true;
    setState(() => _goTrip = null);
    if (dir > 0 && _t < _m) {
      final i = _t;
      _begin(i);
      _frame(0);
      _tween(0, 1, i == 0 ? 1100 : 780, () => _end(1));
    } else if (dir < 0 && _t > 0) {
      final i = _t - 1;
      _begin(i);
      _frame(1);
      _tween(1, 0, i == 0 ? 900 : 780, () => _end(0));
    }
  }

  /// 첫 펼침에서 손대지 않으면 다음 장 귀퉁이를 살짝 들었다 놓아 넘길 수 있음을 보여준다
  void _peek() {
    if (_busy || _t != 1) return;
    _peeked = true;
    _begin(1);
    _frame(0);
    _tween(0, .1, 380, () => _tween(.1, 0, 520, () => _end(0)));
  }

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _tw.stop();
    _timer?.cancel();
    _peekTimer?.cancel();
    if (_busy) {
      _t = _lf >= 0 && _p > .5 ? _lf + 1 : _lf.clamp(0, 99);
      _busy = false;
      _lf = -1;
    }
    final from = widget.from;
    final stageBox = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    double dx = 0, dy = 0, k = _k * .6;
    if (from != null && stageBox != null) {
      final c = stageBox.localToGlobal(_stage.center(Offset.zero));
      dx = from.center.dx - c.dx;
      dy = from.center.dy - c.dy;
      k = from.width / _ppW * (_t > 0 ? .8 : 1);
    }
    final done = Completer<void>();
    _flyTo(from: (_dx, _dy, _k, _a, _x), to: (dx, dy, k, 0, -_ppW / 2), ms: 600, ovFrom: _ov, ovTo: 0, done: done.complete);
    await done.future;
    if (mounted) Navigator.of(context).pop(_goTrip == null ? null : (_goNav ? _goTrip : null));
  }

  bool _goNav = false;

  // ── 끌기·누르기 ───────────────────────────

  void _down(DragStartDetails d) {
    if (_busy && _tw.isAnimating) {
      // 넘기는 중이면 끝까지 보내고 새로 잡는다
      _tw.stop();
      final fin = _p >= .5 ? 1.0 : 0.0;
      _frame(fin);
      _end(fin);
    }
    if (_busy) return;
    _d0 = d.globalPosition;
    _dLast = d.globalPosition;
    _dLastT = _clock.elapsed;
    _dMoved = false;
    _dDir = 0;
    _dV = 0;
  }

  void _move(DragUpdateDetails d) {
    final d0 = _d0;
    if (d0 == null) return;
    // 닫혀 있을 때는 왼쪽으로, 펼쳤을 때는 위로 밀면 앞으로
    final fw = _t == 0 ? -(d.globalPosition.dx - d0.dx) : -(d.globalPosition.dy - d0.dy);
    if (!_dMoved && fw.abs() > 6) {
      _dMoved = true;
      setState(() => _goTrip = null);
      if (fw > 0 && _t < _m) {
        _dDir = 1;
        _begin(_t);
        _dP0 = 0;
      } else if (fw < 0 && _t > 0) {
        _dDir = -1;
        _begin(_t - 1);
        _dP0 = 1;
      }
      if (_dDir != 0) {
        _peeked = true;
        _frame(_dP0);
      }
    }
    final now = _clock.elapsed;
    final cur = _t == 0 ? d.globalPosition.dx : d.globalPosition.dy, last = _t == 0 ? _dLast.dx : _dLast.dy;
    final dt = (now - _dLastT).inMicroseconds / 1000;
    if (dt > 0) {
      _dV = .7 * _dV + .3 * (-(cur - last) / dt);
      _dLast = d.globalPosition;
      _dLastT = now;
    }
    if (_dDir != 0) {
      final span = _ppW * (_lf == 0 ? _sc : _so) * .9;
      setState(() => _frame((_dP0 + fw / span).clamp(0.0, 1.0)));
    }
  }

  void _up(DragEndDetails _) {
    final had = _d0 != null;
    _d0 = null;
    if (!had || _dDir == 0) return;
    final p = _p;
    final to = _dDir > 0 ? ((p > .3 || _dV > .4) ? 1.0 : 0.0) : ((p < .7 || _dV < -.4) ? 0.0 : 1.0);
    _tween(p, to, (160 + 520 * (to - p).abs()).round(), () => _end(to));
  }

  void _tap(TapUpDetails d) {
    if (_busy) return;
    if (_t == 0) return _step(1);
    final box = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final cy = box == null ? 0.0 : box.localToGlobal(_stage.center(Offset.zero)).dy;
    _step(d.globalPosition.dy >= cy ? 1 : -1);
  }

  final _stageKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final home = HomeScope.of(context);
    final cover = coverOf(app.ppCover);
    final visited = home.visited;
    final stamps = home.seals.entries.toList();
    _stamps = stamps;
    // 시안: VISA 쪽은 적어도 6쪽(짝수), 한 쪽에 도장 4개까지
    var v = math.max(6, (stamps.length / 4).ceil());
    v += v % 2;
    _m = v ~/ 2 + 1;
    final pad = MediaQuery.paddingOf(context);

    Widget page(int i) {
      final p = _PageCtx(cover: cover, index: i);
      if (i == 0) return _MapPage(ctx: p, visited: visited.keys.toSet());
      if (i == 1) return _ProfilePage(ctx: p, settings: app, countries: visited.length);
      final k = (i - 2) * 4;
      final onPage = [for (var j = k; j < math.min(k + 4, stamps.length); j++) (j, stamps[j])];
      return _VisaPage(
        ctx: p,
        stamps: onPage,
        look: _stampLook,
        onStamp: (code) {
          final trip = home.trips.where((s) => s.seals.containsKey(code)).firstOrNull;
          setState(() {
            _goTrip = trip?.trip.id;
            _goTitle = trip?.trip.title;
          });
        },
      );
    }

    // 한 장의 면: 커버이거나, 가로로 그린 속지를 -90° 돌려 세운 것(책이 90° 돌면 바로 보인다)
    Widget face(String key, {required bool right}) {
      final r = right ? const BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(9)) : const BorderRadius.horizontal(left: Radius.circular(9), right: Radius.circular(3));
      if (key == 'cover') return SizedBox(width: _ppW, height: _ppH, child: PassportCoverView(cover: cover, unsnap: _unsnap, shadow: false, showTab: !(_busy && _lf == 0)));
      return ClipRRect(
        borderRadius: r,
        child: SizedBox(
          width: _ppW,
          height: _ppH,
          child: Stack(children: [
            RotatedBox(quarterTurns: 3, child: SizedBox(width: _ppH, height: _ppW, child: page(int.parse(key)))),
            // 책등 쪽 그림자(.pp-sp)
            Positioned(
              top: 0,
              bottom: 0,
              left: right ? 0 : null,
              right: right ? null : 0,
              width: 26,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: right ? Alignment.centerLeft : Alignment.centerRight,
                      end: right ? Alignment.centerRight : Alignment.centerLeft,
                      colors: [Colors.black.withValues(alpha: .24), Colors.black.withValues(alpha: .07), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _ov < .5,
            child: Opacity(
              opacity: _ov,
              child: BackdropFilter(
                filter: glassFilter(14),
                child: const ColoredBox(color: Color(0xD60A0C18)),
              ),
            ),
          ),
        ),
        // 책 무대
        Positioned(
          left: 0,
          right: 0,
          top: pad.top + 70,
          bottom: pad.bottom + 120,
          child: LayoutBuilder(builder: (context, box) {
            _stage = box.biggest;
            if (!_started) WidgetsBinding.instance.addPostFrameCallback((_) => _start(_stage));
            return GestureDetector(
              key: _stageKey,
              behavior: HitTestBehavior.opaque,
              onPanStart: _down,
              onPanUpdate: _move,
              onPanEnd: _up,
              onTapUp: _tap,
              child: Stack(clipBehavior: Clip.none, children: [
                const Positioned.fill(child: SizedBox()),
                if (_started)
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Transform(
                      transform: Matrix4.identity()
                        ..translateByDouble(_stage.width / 2 + _dx, _stage.height / 2 + _dy, 0, 1)
                        ..scaleByDouble(_k, _k, 1, 1)
                        ..rotateZ(_a * math.pi / 180)
                        ..translateByDouble(_x - _ppW, -_ppH / 2, 0, 1),
                      child: SizedBox(width: _ppW * 2, height: _ppH, child: _book(face)),
                    ),
                  ),
              ]),
            );
          }),
        ),
        Positioned(
          top: pad.top + 14,
          left: 14,
          child: Opacity(
            opacity: _ov,
            child: Semantics(
              button: true,
              label: tr('여권 닫기', 'Close passport'),
              child: GestureDetector(
                onTap: _close,
                child: const SizedBox(width: 44, height: 44, child: Center(child: LineIcon(LineIcons.close18, color: Colors.white))),
              ),
            ),
          ),
        ),
        if (_goTrip != null && !_busy)
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 84,
            child: Center(
              child: GestureDetector(
                onTap: () {
                  _goNav = true;
                  _close();
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: BackdropFilter(
                    filter: glassFilter(11),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withValues(alpha: .28), width: .5)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(_goTitle ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: .7), fontSize: 14)),
                        ),
                        const SizedBox(width: 10),
                        Text(tr('여정으로 이동', 'Go to journey'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(width: 6),
                        const LineIcon(LineIcons.chevron, size: 7, color: Colors.white),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: pad.bottom + 40,
          child: IgnorePointer(
            child: Opacity(
              opacity: _ov,
              child: Text(
                _t < 2 ? '' : 'Page ${(2 * _t - 2).toString().padLeft(2, '0')} – ${(2 * _t - 1).toString().padLeft(2, '0')}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15, letterSpacing: 1.2, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// 책 한 권(400×270, 책등은 x=200): 종이 덩어리(eL·eR), 왼쪽 장, 오른쪽 장, 넘기는 장
  Widget _book(Widget Function(String key, {required bool right}) face) {
    final turning = _busy && _lf >= 0;
    final i = _lf;
    final p0 = turning && i == 0 ? _p : (_t > 0 ? 1.0 : 0.0);
    final showL = turning ? i > 0 : _t > 0;
    final lKey = turning ? (i > 0 ? _bk(i - 1) : null) : (_t > 0 ? _bk(_t - 1) : null);
    final rKey = turning ? _fk(i + 1) : _fk(_t);

    Widget edge({required bool right, double opacity = 1}) => Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFE9E5D8),
              borderRadius: right ? const BorderRadius.horizontal(left: Radius.circular(3), right: Radius.circular(9)) : const BorderRadius.horizontal(left: Radius.circular(9), right: Radius.circular(3)),
              boxShadow: [
                BoxShadow(color: const Color(0xFFD5D0BF), offset: Offset(right ? .8 : -.8, .8)),
                // 다크 모드에선 검은 덩어리로 보여서 큰 그림자를 그리지 않는다
                if (!AppColors.of(context).dark) BoxShadow(color: Colors.black.withValues(alpha: .55), blurRadius: 46),
              ],
            ),
            child: const SizedBox(width: _ppW, height: _ppH),
          ),
        );

    final children = <Widget>[
      Positioned(left: 0, top: 0, child: edge(right: false, opacity: p0)),
      Positioned(left: _ppW, top: 0, child: edge(right: true)),
      if (showL && lKey != null) Positioned(left: 0, top: 0, child: RepaintBoundary(child: face(lKey, right: false))),
      Positioned(left: _ppW, top: 0, child: RepaintBoundary(child: face(rKey, right: true))),
      // 스냅 손잡이: 뒤 커버 바깥 가장자리에 붙어 있어, 펼치면 아래쪽 장(R) 끝에서 바깥으로 늘어진다
      if (_strap != null && (_t > 0 || (turning && i == 0))) _strap!(turning && i == 0 ? (_p * 4).clamp(0.0, 1.0) : 1.0),
    ];

    if (turning && i == 0) {
      // 커버 경첩: 책등을 축으로 -180°까지. 앞면은 커버, 뒷면은 0쪽(왼쪽 장이 될 쪽)
      final ang = _p * math.pi;
      final shade = math.sin(math.pi * _p) * .5;
      final showBack = ang > math.pi / 2;
      children.add(Positioned(
        left: _ppW,
        top: 0,
        child: IgnorePointer(child: ColoredBox(color: Colors.black.withValues(alpha: (1 - _p) * .4), child: const SizedBox(width: _ppW, height: _ppH))),
      ));
      children.add(Positioned(
        left: _ppW,
        top: 0,
        child: Transform(
          // 원근(900)은 이 장 가운데 기준
          transform: Matrix4.identity()
            ..translateByDouble(_ppW / 2, _ppH / 2, 0, 1)
            ..multiply(Matrix4.identity()..setEntry(3, 2, 1 / 900))
            ..translateByDouble(-_ppW / 2, -_ppH / 2, 0, 1)
            ..rotateY(ang),
          child: SizedBox(
            width: _ppW,
            height: _ppH,
            child: Stack(children: [
              if (!showBack)
                face('cover', right: true)
              else
                Transform(alignment: Alignment.center, transform: Matrix4.diagonal3Values(-1, 1, 1), child: face(_bk(0), right: false)),
              IgnorePointer(child: ColoredBox(color: const Color(0xFF05091A).withValues(alpha: shade), child: const SizedBox(width: _ppW, height: _ppH))),
            ]),
          ),
        ),
      ));
    } else if (turning) {
      // 원기둥 말림: 바깥 가장자리에서 책등 쪽으로 반지름 R인 원기둥이 굴러온다
      const w = _ppW;
      final c = w * (1 - _p), r = _ppR * math.min(1, (1 - _p) * 3.5);
      final fKey = _fk(i), bKey = _bk(i);
      final strips = <(double, Widget)>[];
      for (var k = 0; k < _ppN; k++) {
        final xm = (k + .5) * _ppSW, s = xm - c;
        var x = xm, z = 0.0, th = 0.0;
        if (s > 0) {
          if (r < .6) {
            x = c - s;
            th = math.pi;
          } else {
            th = s / r;
            if (th < math.pi) {
              x = c + r * math.sin(th);
              z = r * (1 - math.cos(th));
            } else {
              x = c - (s - math.pi * r);
              z = 2 * r;
              th = math.pi;
            }
          }
        }
        final sn = math.sin(th), front = th < math.pi / 2;
        final dark = front ? .5 * math.pow(sn, 1.2) : .06 + .5 * sn;
        final hi = front ? math.max(0, 1 - (th - .8).abs() / .45) * .5 : math.max(0, 1 - (th - 2.3).abs() / .5) * .18;
        const sw = _ppSW + .6;
        final content = front
            ? _slice(face(fKey, right: true), -k * _ppSW)
            : Transform(
                alignment: Alignment.center,
                transform: Matrix4.diagonal3Values(-1, 1, 1),
                child: DecoratedBox(
                  decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment(-.3, -1), end: Alignment(.3, 1), colors: [Color(0xFFF4F0E6), Color(0xFFE8E3D3)])),
                  child: _slice(face(bKey, right: false), -(w - (k + 1) * _ppSW)),
                ),
              );
        strips.add((
          z * 4 + (th >= math.pi ? 1 : 0),
          Positioned(
            left: _ppW,
            top: 0,
            child: Transform(
              // 원근 900, 소실점은 책등 가운데(0, 50%). CSS의 z(앞으로)는 Flutter에서 -z.
              transform: Matrix4.identity()
                ..translateByDouble(0, _ppH / 2, 0, 1)
                ..multiply(Matrix4.identity()..setEntry(3, 2, 1 / 900))
                ..translateByDouble(0, -_ppH / 2, 0, 1)
                ..translateByDouble(x - sw / 2 + sw / 2, _ppH / 2, -z, 1)
                ..rotateY(th)
                ..translateByDouble(-sw / 2, -_ppH / 2, 0, 1),
              child: SizedBox(
                width: sw,
                height: _ppH,
                child: Stack(fit: StackFit.expand, children: [
                  content,
                  IgnorePointer(child: ColoredBox(color: const Color(0xFF0A0F1E).withValues(alpha: dark.toDouble()))),
                  IgnorePointer(child: ColoredBox(color: Colors.white.withValues(alpha: hi.toDouble()))),
                ]),
              ),
            ),
          ),
        ));
      }
      // 말린 장이 오른쪽 장에 드리우는 그림자
      final lift = ((w - c) / 36).clamp(0.0, 1.0) * (c / 40).clamp(0.0, 1.0);
      children.add(Positioned(
        left: _ppW + c + r * .5,
        top: 0,
        width: 70,
        height: _ppH,
        child: IgnorePointer(
          child: Opacity(
            opacity: (lift * .55).clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.black.withValues(alpha: .6), Colors.black.withValues(alpha: .18), Colors.transparent], stops: const [0, .45, 1]),
              ),
            ),
          ),
        ),
      ));
      strips.sort((a, b) => a.$1.compareTo(b.$1));
      children.addAll(strips.map((s) => s.$2));
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }

  /// 펼친 여권의 손잡이(탭 그림을 좌우로 뒤집어 R 장 바깥 가장자리에 단다). 탭이 없는 커버면 null.
  Widget Function(double opacity)? get _strap {
    final cover = coverOf(AppScope.read(context).ppCover);
    final t = cover.tab;
    if (t == null) return null;
    final l = t.left / 1024 * _ppW, top = t.top / 1382 * _ppH;
    final tw = _ppW - l, th = (t.bottom - t.top) / 1382 * _ppH;
    final r = t.radius / 200 * _ppW;
    return (op) => Positioned(
          left: _ppW * 2 - 3,
          top: top,
          width: tw,
          height: th,
          child: Opacity(
            opacity: op,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(-1, 1, 1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.horizontal(left: Radius.circular(r)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .35), blurRadius: 3, offset: const Offset(0, 1.2))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.horizontal(left: Radius.circular(r)),
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: _ppW,
                    maxWidth: _ppW,
                    minHeight: _ppH,
                    maxHeight: _ppH,
                    child: Transform.translate(
                      offset: Offset(-l, -top),
                      child: SizedBox(width: _ppW, height: _ppH, child: Image.asset(cover.tabAsset, fit: BoxFit.fill)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
  }

  /// 한 면에서 [left]만큼 밀어 띠 하나만큼 보이게
  Widget _slice(Widget face, double left) => ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: _ppW,
          maxWidth: _ppW,
          minHeight: _ppH,
          maxHeight: _ppH,
          child: Transform.translate(offset: Offset(left, 0), child: face),
        ),
      );
}

class _PageCtx {
  const _PageCtx({required this.cover, required this.index});
  final PassportCover cover;
  final int index;
  Color get paper => cover.page;
  Color get ink => cover.ink;
}

/// 속지 한 쪽의 바탕: 커버에 속지 그림 묶음이 있으면 그 그림을 꽉 채워 깔고, 없으면 [painter]로 무늬를 그린다.
class _Paper extends StatelessWidget {
  const _Paper({required this.ctx, required this.painter, required this.child});
  final _PageCtx ctx;
  final CustomPainter painter;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final art = ctx.cover.pageArt(ctx.index);
    if (art == null) return CustomPaint(painter: painter, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(color: ctx.paper, image: DecorationImage(image: AssetImage(art), fit: BoxFit.fill, filterQuality: FilterQuality.medium)),
      child: child,
    );
  }
}

/// 속지 바탕: 종이색 + 길로셰(보안 무늬) 로제트와 물결
class _PaperPainter extends CustomPainter {
  _PaperPainter(this.c, {this.seed = 0, this.rosette = true, this.scenery = false, this.pattern = .13});
  final _PageCtx c;
  final int seed;
  final bool rosette, scenery;

  /// 물결·로제트 무늬의 진하기(잉크 불투명도)
  final double pattern;

  /// VISA 쪽 아래의 풍경: 겹치는 언덕과 물결, 이따금 돛단배
  void _scenery(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final r = math.Random(seed * 17 + 3);
    for (var k = 0; k < 2; k++) {
      final base = h * (.62 + k * .06);
      final peak = w * (.2 + r.nextDouble() * .6);
      final p = Path()
        ..moveTo(0, h)
        ..lineTo(0, base)
        ..quadraticBezierTo(peak * .6, base - h * (.12 + r.nextDouble() * .1), peak, base - h * (.16 + r.nextDouble() * .08))
        ..quadraticBezierTo(peak + (w - peak) * .5, base - h * .02, w, base + h * .02)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(p, Paint()..color = c.ink.withValues(alpha: .06 + k * .03));
    }
    final wave = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = c.ink.withValues(alpha: .22);
    for (var k = 0; k < 4; k++) {
      final p = Path();
      final y0 = h * (.78 + k * .05);
      for (double x = 0; x <= w; x += 2) {
        final y = y0 + math.sin(x / 9 + k * 1.3 + seed) * 2.2;
        x == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      canvas.drawPath(p, wave);
    }
    if (seed.isEven) {
      final bx = w * (.62 + r.nextDouble() * .25), by = h * .76;
      final hull = Path()
        ..moveTo(bx - 14, by)
        ..lineTo(bx + 14, by)
        ..lineTo(bx + 9, by + 6)
        ..lineTo(bx - 9, by + 6)
        ..close();
      canvas.drawPath(hull, Paint()..color = const Color(0xFFB08A63).withValues(alpha: .7));
      canvas.drawPath(
          Path()
            ..moveTo(bx, by - 1)
            ..lineTo(bx, by - 26)
            ..lineTo(bx + 12, by - 4)
            ..close(),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .8
            ..color = c.ink.withValues(alpha: .45));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = c.paper);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .35
      ..color = c.ink.withValues(alpha: pattern);
    // 물결
    for (var k = 0; k < 6; k++) {
      final p = Path();
      final y0 = size.height * (.12 + k * .035);
      for (double x = 0; x <= size.width; x += 3) {
        final y = y0 + math.sin(x / 14 + k * .7 + seed) * 3;
        x == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      canvas.drawPath(p, line);
    }
    if (scenery) _scenery(canvas, size);
    if (!rosette) return;
    final o = Offset(size.width * (seed.isEven ? .5 : .42), size.height * .55);
    for (var i = 0; i < 36; i++) {
      final a = i * math.pi / 18;
      canvas.drawCircle(o + Offset(math.cos(a), math.sin(a)) * 22, 30, line);
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.c.cover != c.cover || old.seed != seed || old.pattern != pattern;
}

/// 여권 지도에서 다녀온 나라 색(남색). 색 고르기는 없앴다.
const mapDefaultColor = Color(0xFF1B2A44);

/// 여권 첫 쪽: 점 세계지도. 점을 누르면 나라 이름이 잠깐 뜬다.
class _MapPage extends StatefulWidget {
  const _MapPage({required this.ctx, required this.visited});
  final _PageCtx ctx;
  final Set<String> visited;
  @override
  State<_MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<_MapPage> {
  (int, int, int)? _tip; // 행, 열, 나라 번호
  Timer? _tipTimer;

  @override
  void dispose() {
    _tipTimer?.cancel();
    super.dispose();
  }

  void _tap(Offset p, Size size) {
    final w = World.instance;
    final col = (p.dx / size.width * w.cols).floor(), row = (p.dy / size.height * w.rows).floor();
    // 누른 곳에서 가장 가까운 점(한 칸 안)
    (int, int, int)? best;
    var bd = 99.0;
    for (final d in w.dots) {
      final dd = ((d.$1 - row).abs() + (d.$2 - col).abs()).toDouble();
      if (dd < bd && dd <= 2) {
        bd = dd;
        best = d;
      }
    }
    if (best == null) return;
    setState(() => _tip = best);
    _tipTimer?.cancel();
    _tipTimer = Timer(const Duration(milliseconds: 2200), () {
      if (mounted) setState(() => _tip = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    // 지도 색 고르기는 없앴다: 다녀온 나라는 늘 기본 남색
    const color = mapDefaultColor;
    final ctx = widget.ctx;
    return _Paper(
      // 지도 쪽은 무늬를 60% 더 진하게(.13 → .208)
      ctx: ctx,
      painter: _PaperPainter(ctx, rosette: true, pattern: .13 * 1.6),
      child: Stack(children: [
        // 지도는 바탕 상자 없이 쪽을 최대한 채우고 위아래 가운데에 둔다
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Center(
            child: LayoutBuilder(builder: (context, box) {
                final w = World.instance;
                final fitW = math.min(box.maxWidth, box.maxHeight * w.cols / w.rows);
                final size = Size(fitW, fitW * w.rows / w.cols);
                final tip = _tip;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _tap(d.localPosition, size),
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Positioned.fill(child: CustomPaint(painter: _DotsPainter(w, widget.visited, color, ctx.ink.withValues(alpha: .42), highlight: tip?.$3, glassOn: ctx.paper))),
                      if (tip != null)
                        Positioned(
                          left: ((tip.$2 + .5) / w.cols * size.width - 45).clamp(0.0, size.width - 90),
                          top: tip.$1 / w.rows * size.height - 20,
                          width: 90,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(color: const Color(0xEE1D1D1F), borderRadius: BorderRadius.circular(5)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                FlagImage(w.countries[tip.$3].$1, height: 6),
                                const SizedBox(width: 3),
                                Flexible(
                                  child: Text(
                                    '${w.name(w.countries[tip.$3].$1)}${widget.visited.contains(w.countries[tip.$3].$1) ? tr('  ·  다녀왔어요', '  ·  Visited') : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 6, color: Colors.white, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ),
                    ]),
                  ),
                );
              }),
          ),
        ),
      ]),
    );
  }
}

/// 점(픽셀)으로 그린 세계지도. 다녀온 나라는 [color], 안 간 나라는 [dim].
class DotWorldMap extends StatelessWidget {
  const DotWorldMap({super.key, required this.visited, required this.color, required this.dim});
  final Set<String> visited;
  final Color color, dim;
  @override
  Widget build(BuildContext context) {
    final w = World.instance;
    return AspectRatio(aspectRatio: w.cols / w.rows, child: CustomPaint(painter: _DotsPainter(w, visited, color, dim)));
  }
}

/// 다녀온 나라 점은 거의 한 칸(.98칸), 안 간 나라 점은 조금 작게(.88~.9칸), 둥근 네모.
/// [glassOn]을 주면 점마다 리퀴드 글라스처럼 그린다: 반투명 몸통 + 위쪽 빛 + 얇은 흰 테두리.
/// 유리의 밝기는 바탕(여권 속지) 밝기를 따른다. 밝은 종이에는 살짝 어두운 유리, 어두운 종이에는 밝은 유리.
class _DotsPainter extends CustomPainter {
  _DotsPainter(this.w, this.visited, this.color, this.dim, {this.highlight, this.glassOn});
  final World w;
  final Set<String> visited;
  final Color color, dim;
  final int? highlight;
  final Color? glassOn;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / w.cols, ch = size.height / w.rows;
    final codes = [for (final c in w.countries) c.$1];
    final hl = const Color(0xFFFFB020);
    final bg = glassOn;
    if (bg == null) {
      final on = Paint()..color = color;
      final off = Paint()..color = dim;
      final hlp = Paint()..color = hl;
      for (final (row, col, ci) in w.dots) {
        final hit = visited.contains(codes[ci]);
        final s = hit ? .98 : .88, o = hit ? .01 : .06;
        final r = RRect.fromRectAndRadius(Rect.fromLTWH((col + o) * cw, (row + o) * ch, s * cw, s * ch), Radius.circular(.22 * cw));
        canvas.drawRRect(r, ci == highlight ? hlp : (hit ? on : off));
      }
      return;
    }
    final lum = bg.computeLuminance();
    final light = lum > .4;
    // 안 간 나라 유리: 종이 밝기에 따라 짙기·밝기가 바뀐다
    final offBody = Paint()..color = light ? Color.lerp(bg, dim.withValues(alpha: 1), .5)!.withValues(alpha: .82) : Colors.white.withValues(alpha: .3 + lum * .3);
    final onBody = Paint()..color = color.withValues(alpha: .82);
    final hlBody = Paint()..color = hl.withValues(alpha: .9);
    final shine = Paint()..color = Colors.white.withValues(alpha: light ? .5 : .35);
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.25, cw * .09)
      ..color = Colors.white.withValues(alpha: light ? .75 : .4);
    final shade = Paint()..color = Colors.black.withValues(alpha: light ? .07 : .18);
    for (final (row, col, ci) in w.dots) {
      final hit = visited.contains(codes[ci]);
      final s = hit ? .98 : .9, o = hit ? .01 : .05;
      final rect = Rect.fromLTWH((col + o) * cw, (row + o) * ch, s * cw, s * ch);
      final rad = Radius.circular(.3 * cw);
      final r = RRect.fromRectAndRadius(rect, rad);
      // 아래로 살짝 지는 그림자, 몸통, 위쪽 빛, 테두리
      canvas.drawRRect(r.shift(Offset(0, ch * .08)), shade);
      canvas.drawRRect(r, ci == highlight ? hlBody : (hit ? onBody : offBody));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + rect.width * .16, rect.top + rect.height * .1, rect.width * .68, rect.height * .3), Radius.circular(rect.height * .15)), shine);
      canvas.drawRRect(r.deflate(rim.strokeWidth / 2), rim);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.visited != visited || old.color != color || old.highlight != highlight || old.glassOn != glassOn || old.dim != dim;
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage({required this.ctx, required this.settings, required this.countries});
  final _PageCtx ctx;
  final AppSettings settings;
  final int countries;

  static const _mon = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final issued = '${now.day.toString().padLeft(2, '0')} ${_mon[now.month - 1]} ${now.year}';
    final name = settings.name.trim().isEmpty ? 'TRAVELER' : settings.name.trim().toUpperCase();
    // 여권 번호 대신 쓰는 기록 번호(이름에서 만든 고정 값)
    final log = (name.codeUnits.fold<int>(598983, (a, b) => (a * 31 + b) % 900000) + 100000).toString();
    final ink = ctx.ink;
    TextStyle lab() => TextStyle(fontSize: 6, color: ink.withValues(alpha: .55));
    TextStyle val() => TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: ink);
    Widget field(String l, String v) => Expanded(
          child: Container(
            padding: const EdgeInsets.only(bottom: 2),
            margin: const EdgeInsets.only(right: 10, bottom: 6),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: ink.withValues(alpha: .25), width: .4))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l, style: lab()),
              const SizedBox(height: 1),
              Text(v, style: val(), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        );
    final photo = settings.ppPhotoPath;
    final mrz1 = 'T<STP<<${name.replaceAll(' ', '<')}'.padRight(44, '<').substring(0, 44);
    final mrz2 = 'SP$log<STP${now.year % 100}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}<<${countries.toString().padLeft(3, '0')}'.padRight(44, '<').substring(0, 44);
    return _Paper(
      ctx: ctx,
      painter: _PaperPainter(ctx, seed: 1),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TRAVELER PROFILE', style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: ink)),
          const SizedBox(height: 8),
          Expanded(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Column(children: [
                Container(
                  width: 58,
                  height: 72,
                  decoration: BoxDecoration(color: const Color(0xFFFCEFD9), border: Border.all(color: ink.withValues(alpha: .3), width: .5)),
                  child: photo == null
                      ? Center(child: Text('?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: ink.withValues(alpha: .25))))
                      : Image.file(File(MediaFiles.instance.resolve(photo)), fit: BoxFit.cover),
                ),
                const SizedBox(height: 4),
                Text('STP$log'.substring(0, 8), style: TextStyle(fontSize: 9, fontFamily: 'monospace', fontWeight: FontWeight.w700, letterSpacing: 1, color: ink.withValues(alpha: .35))),
              ]),
              const SizedBox(width: 10),
              Expanded(
                child: Column(children: [
                  Row(children: [field('Type', 'T'), field('Code', 'STP')]),
                  Row(children: [field('Log No.', 'SP-$log')]),
                  Row(children: [field('Name', name)]),
                  Row(children: [field('Issued', issued), field('Countries', '$countries')]),
                ]),
              ),
            ]),
          ),
          Container(
            width: double.infinity,
            color: Colors.white.withValues(alpha: .35),
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
            child: Text('$mrz1\n$mrz2', style: TextStyle(fontSize: 5.6, height: 1.45, fontFamily: 'monospace', color: ink, letterSpacing: .3)),
          ),
        ]),
      ),
    );
  }
}

class _VisaPage extends StatelessWidget {
  const _VisaPage({required this.ctx, required this.stamps, required this.onStamp, required this.look});
  final _PageCtx ctx;
  final (double, double) Function(String code) look;
  final List<(int, MapEntry<String, String>)> stamps;
  final ValueChanged<String> onStamp;

  static const _colors = [Color(0xFFC0303C), Color(0xFF2B4C9B), Color(0xFF2E7A4E), Color(0xFF7A3E9D)];
  // 도장 칸 위치(쪽 크기 270×200 기준 비율)와 기울기. 칸은 [stampW]×[stampH].
  static const _spots = [(.04, .1, -.14), (.54, .08, .11), (.08, .56, .08), (.57, .53, -.1)];
  static const stampW = 95.0, stampH = 73.0;

  @override
  Widget build(BuildContext context) {
    return _Paper(
      ctx: ctx,
      painter: _PaperPainter(ctx, seed: ctx.index, rosette: true, scenery: true),
      child: Stack(children: [
        Positioned(
          top: 6,
          left: 0,
          right: 0,
          child: Text('VISA', textAlign: TextAlign.center, style: TextStyle(fontSize: 7, letterSpacing: 2, fontWeight: FontWeight.w700, color: ctx.ink.withValues(alpha: .45))),
        ),
        Positioned(
          bottom: 6,
          left: ctx.index.isEven ? 8 : null,
          right: ctx.index.isOdd ? 8 : null,
          child: Text(ctx.index.toString().padLeft(2, '0'), style: TextStyle(fontSize: 7, color: ctx.ink.withValues(alpha: .4), fontFeatures: const [FontFeature.tabularFigures()])),
        ),
        for (final (k, (j, e)) in stamps.indexed)
          Positioned(
            left: 270 * _spots[k].$1 + (j % 3) * 6,
            top: 200 * _spots[k].$2,
            child: Builder(builder: (context) {
              final (o, s) = look(e.key);
              return Opacity(
                opacity: o,
                child: GestureDetector(
                  onTap: () => onStamp(e.key),
                  child: Transform.rotate(
                    angle: _spots[k].$3 + (j % 2) * .1,
                    child: Transform.scale(scale: s, child: CountryStamp(code: e.key, day: e.value, color: _colors[j % _colors.length], size: stampH, width: stampW)),
                  ),
                ),
              );
            }),
          ),
      ]),
    );
  }
}

/// 입국 도장. [code]는 도장 키('JP' 또는 'JP-tokyo').
/// 도장 그림(assets/marks/seal)이 있으면 잉크 색을 입히고 날짜·이름을 빈 칸에 쓰고,
/// 없으면 둥근 테두리에 나라 이름, 가운데 날짜와 ENTRY를 그린다.
class CountryStamp extends StatelessWidget {
  const CountryStamp({super.key, required this.code, required this.day, required this.color, this.size = 92, double? width}) : width = width ?? size;
  final String code, day;
  final Color color;

  /// 도장이 들어갈 칸(너비 [width] × 높이 [size]). 도장 그림은 잉크 부분을 이 칸에 꽉 맞추고,
  /// 코드로 그린 기본 도장은 칸 안의 정사각형에 그린다.
  final double size, width;

  static const _mon = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

  /// '2026-12-08' → '08 DEC 2026'
  static String dateText(String day) {
    final d = DateTime.tryParse(day);
    return d == null ? day : '${d.day.toString().padLeft(2, '0')} ${_mon[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final cat = MarkCatalog.maybeInstance;
    final art = cat?.seal(code);
    final side = math.min(width, size);
    Widget painted(String c) => Center(child: SizedBox.square(dimension: side, child: CustomPaint(painter: _StampPainter(c, day, color))));
    if (art == null) return SizedBox(width: width, height: size, child: painted(MarkCatalog.countryOf(code)));
    final seal = art.seal!;
    // 투명 여백을 빼고 잉크 부분(bbox)이 칸에 꽉 차게: 그림 한 변의 크기 [k]와 위치
    final b = seal.bbox;
    final k = math.min(width / b.width, size / b.height);
    final ox = (width - b.width * k) / 2 - b.left * k, oy = (size - b.height * k) / 2 - b.top * k;
    final ink = color.withValues(alpha: .85);
    final name = seal.nameBox == null ? null : (cat!.nameOf(art.key) ?? World.instance.name(art.country)).toUpperCase();
    Widget slot(Rect r, String text) => Positioned(
          left: ox + r.left * k,
          top: oy + r.top * k,
          width: r.width * k,
          height: r.height * k,
          // 대문자·숫자만 쓰므로 글줄의 위아래 여백만큼 키워 대문자가 칸 높이를 꽉 채우게 하고,
          // 자간을 좁혀 너비보다 높이에 맞춰지게 한다(글자가 더 크게)
          child: OverflowBox(
            maxHeight: r.height * k * 1.38,
            maxWidth: r.width * k * 1.06,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Text(text, maxLines: 1, style: TextStyle(fontSize: 40, height: 1, fontWeight: FontWeight.w800, letterSpacing: .6, color: ink)),
            ),
          ),
        );
    return SizedBox(
      width: width,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: ox,
          top: oy,
          width: k,
          height: k,
          child: Image.asset(seal.asset, color: ink, colorBlendMode: BlendMode.srcIn, filterQuality: FilterQuality.medium, errorBuilder: (_, __, ___) => painted(art.country)),
        ),
        slot(seal.date, dateText(day)),
        if (name != null) slot(seal.nameBox!, name),
      ]),
    );
  }
}

class _StampPainter extends CustomPainter {
  _StampPainter(this.code, this.day, this.color);
  final String code, day;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    final ink = Paint()
      ..color = color.withValues(alpha: .85)
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(c, r, ink..strokeWidth = 2.2);
    canvas.drawCircle(c, r * .74, ink..strokeWidth = 1);
    // 테두리 글자: 위에는 나라 이름, 아래는 코드
    _arc(canvas, c, r * .87, World.instance.name(code), -math.pi / 2, r * .19, top: true);
    _arc(canvas, c, r * .87, '$code · ENTRY', math.pi / 2, r * .15, top: false);
    final date = CountryStamp.dateText(day);
    final box = Rect.fromCenter(center: c, width: r * 1.3, height: r * .36);
    canvas.drawRect(box, ink..strokeWidth = 1);
    _text(canvas, date, c, r * .19, FontWeight.w700);
    final plane = TextPainter(
      text: TextSpan(text: String.fromCharCode(Icons.flight_rounded.codePoint), style: TextStyle(fontFamily: Icons.flight_rounded.fontFamily, package: Icons.flight_rounded.fontPackage, fontSize: r * .3, color: color.withValues(alpha: .9))),
      textDirection: TextDirection.ltr,
    )..layout();
    plane.paint(canvas, c - Offset(plane.width / 2, r * .42 + plane.height / 2));
  }

  void _text(Canvas canvas, String s, Offset c, double fs, FontWeight w) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontSize: fs, color: color.withValues(alpha: .9), fontWeight: w, letterSpacing: .4)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  void _arc(Canvas canvas, Offset c, double r, String s, double mid, double fs, {required bool top}) {
    final chars = s.characters.toList();
    final pts = [
      for (final ch in chars)
        TextPainter(text: TextSpan(text: ch, style: TextStyle(fontSize: fs, fontWeight: FontWeight.w700, color: color.withValues(alpha: .9))), textDirection: TextDirection.ltr)..layout()
    ];
    final total = pts.fold<double>(0, (a, p) => a + p.width + fs * .08);
    var a = mid - (top ? 1 : -1) * total / r / 2;
    for (final p in pts) {
      final step = (p.width + fs * .08) / r;
      final ang = a + (top ? 1 : -1) * step / 2;
      canvas.save();
      canvas.translate(c.dx + math.cos(ang) * r, c.dy + math.sin(ang) * r);
      canvas.rotate(ang + (top ? math.pi / 2 : -math.pi / 2));
      p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
      canvas.restore();
      a += (top ? 1 : -1) * step;
    }
  }

  @override
  bool shouldRepaint(_StampPainter old) => old.code != code || old.day != day || old.color != color;
}
