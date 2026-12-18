import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../services/world.dart';
import '../../state/app_settings.dart';
import '../../state/home_store.dart';
import 'passport.dart';
import 'passport_3d.dart';
import '../../widgets/motion.dart';

/// 세계지도 탭(여정 확인): 선반 위의 닫힌 여권과 방문 비율.
/// 여권을 누르면 열리고, 첫 쪽에 점 세계지도가 있다.
class WorldView extends StatefulWidget {
  const WorldView({super.key, required this.active, this.onOpenTrip});
  final bool active;
  final ValueChanged<String>? onOpenTrip;
  @override
  State<WorldView> createState() => _WorldViewState();
}

class _WorldViewState extends State<WorldView> with TickerProviderStateMixin {
  // 가만히 있을 때 천천히 흔들리는 자세, 손가락을 따라 기우는 자세
  late final _sway = AnimationController(vsync: this, duration: const Duration(seconds: 8));
  late final _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  double _nx = 0, _ny = 0; // 손가락 기울기(-1..1)
  double _bx = 0, _by = 0; // 놓은 자리(되돌아가는 출발점)
  bool _hidden = false; // 여권이 열려 있는 동안 선반의 여권은 숨긴다
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    _back.addListener(() => setState(() {
          final v = Curves.easeOutBack.transform(_back.value);
          _nx = _bx * (1 - v);
          _ny = _by * (1 - v);
        }));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.loop(_sway, context); // 모션 줄이기면 멈춘다
  }

  @override
  void dispose() {
    _sway.dispose();
    _back.dispose();
    super.dispose();
  }

  void _tilt(Offset local, Size s) {
    _back.stop();
    setState(() {
      _nx = ((local.dx - s.width / 2) / 260).clamp(-1.0, 1.0);
      _ny = ((local.dy - s.height / 2) / 320).clamp(-1.0, 1.0);
    });
  }

  void _release() {
    _bx = _nx;
    _by = _ny;
    _back.forward(from: 0);
  }

  Future<void> _open() async {
    // 정면으로 세운 뒤(시안의 pose(0,0)) 그 자리에서 커지며 열린다
    _back.stop();
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    final rect = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    setState(() {
      _nx = 0;
      _ny = 0;
    });
    await Future<void>.delayed(const Duration(milliseconds: 170));
    if (!mounted) return;
    final id = await showPassport(context, from: rect, onShown: () {
      if (mounted) setState(() => _hidden = true);
    });
    if (mounted) setState(() => _hidden = false);
    if (id != null) widget.onOpenTrip?.call(id);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final app = AppScope.of(context);
    final home = HomeScope.of(context);
    final n = home.visited.length;
    final pct = n / World.denominator * 100;
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    // 시안: 여권(폭 224)과 비율 줄을 한 덩어리로 화면 가운데에
    final ppW = math.min(size.width * .545, 224.0);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, pad.top + 22, 20, pad.bottom + 96),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Semantics(
                button: true,
                label: tr('나의 여권 열기', 'Open my passport'),
                child: GestureDetector(
                  onTap: _open,
                  onPanDown: (d) => _tilt(d.localPosition, Size(ppW, ppW * Passport3D.aspect)),
                  onPanUpdate: (d) => _tilt(d.localPosition, Size(ppW, ppW * Passport3D.aspect)),
                  onPanEnd: (_) => _release(),
                  onPanCancel: _release,
                  child: Opacity(
                    opacity: _hidden ? 0 : 1,
                    child: AnimatedBuilder(
                      animation: _sway,
                      builder: (_, __) {
                        // 쉬는 자세: 오른쪽 옆면(종이)이 살짝 보이게, 천천히 흔들림 + 손가락 기울기
                        final ry = .07 + _nx * .45;
                        final rx = -.05 - _ny * .35;
                        return Passport3D(key: _key, cover: coverOf(app.ppCover), width: ppW, rx: rx, ry: ry);
                      },
                    ),
                  ),
                ),
              ),              const SizedBox(height: 40),
              Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: math.min(1, n / World.denominator)),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => CustomPaint(painter: _Ring(v, c)),
                  ),
                ),
                const SizedBox(width: 18),
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('${n > 0 && pct < 10 ? pct.toStringAsFixed(1) : pct.round()}%',
                      style: TextStyle(fontSize: 38, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -.76, color: c.ink, fontFeatures: const [FontFeature.tabularFigures()])),
                  const SizedBox(height: 4),
                  Semantics(
                    label: tr('분모 ${World.denominator}개국: ${World.denominatorNote}', 'Out of ${World.denominator} countries: ${World.denominatorNote}'),
                    child: Text(tr('방문한 나라 $n/${World.denominator}', 'Countries visited $n/${World.denominator}'), style: TextStyle(fontSize: 13, color: c.ink2, fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                ]),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
class _Ring extends CustomPainter {
  _Ring(this.v, this.c);
  final double v;
  final AppColors c;
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCircle(center: size.center(Offset.zero), radius: size.width * 26 / 64);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = c.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .08);
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    final on = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = c.ink;
    canvas.drawArc(r, -math.pi / 2, math.max(.02, v * math.pi * 2), false, on);
  }

  @override
  bool shouldRepaint(_Ring old) => old.v != v || old.c.dark != c.dark;
}
