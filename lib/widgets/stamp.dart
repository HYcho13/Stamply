import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/marks.dart';
import '../services/world.dart';

/// 여행의 우표: 여행 도시의 우표 그림 → 나라 우표 그림 → 예전 나라 그림 → 국기 순서로 고른다.
/// 우표 그림(assets/marks/postage)은 흰 여백까지 그려져 있어 그 가장자리를 톱니로 오려 쓰고,
/// 나머지는 앱이 흰 종이와 톱니(구멍)를 그린다.
class StampView extends StatelessWidget {
  const StampView({super.key, required this.trip, this.width = 40, this.visit = 0});
  final Trip trip;
  final double width;

  /// 같은 우표의 곳에 앞서 간 횟수. 1 이상이면 그곳의 다른 우표 그림이 나온다.
  final int visit;

  static String? artOf(Trip t, {int visit = 0}) => MarkCatalog.maybeInstance?.postage(t.city ?? t.country, visit: visit);

  @override
  Widget build(BuildContext context) {
    final art = artOf(trip, visit: visit);
    if (art != null) return _art(art);
    return _framed();
  }

  /// 우표 그림 파일에서 그림만 있는 자리(430×560 중 (30,30)~(400,448)). 아래의 이름 띠와 흰 여백은 쓰지 않는다.
  static const _artBox = Rect.fromLTRB(30, 30, 400, 448);

  /// 그림 자리의 가로:세로. 우표는 이 그림이 흰 테두리 안을 꽉 채운다.
  static double get artAspect => _artBox.width / _artBox.height;

  /// 흰 테두리 두께(폭 대비). 톱니 구멍(반지름 폭의 5.4%)은 이 테두리 안에서만 파인다.
  static const border = .1;

  /// 우표 전체(테두리 포함) 높이
  static double heightFor(double width) => (width * (1 - 2 * border)) / artAspect + 2 * width * border;

  /// 우표 그림 둘레의 흰 종이를 톱니 모양으로 오려 낸다. 그림자도 톱니를 따라 진다.
  /// 그림 파일의 이름 띠는 잘라 내고 그림만 테두리 안에 꽉 차게 그린다.
  Widget _art(String asset) {
    final k = width / 43;
    final h = heightFor(width);
    final teeth = PerforatedClipper(hole: width * .054, step: width * .135, edgeOnly: true);
    final b = width * border;
    final scale = (width - 2 * b) / _artBox.width;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(fit: StackFit.expand, children: [
        Transform.translate(
          offset: Offset(0, 2 * k),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 1.5 * k, sigmaY: 1.5 * k),
            child: ClipPath(clipper: teeth, child: ColoredBox(color: Colors.black.withValues(alpha: .22))),
          ),
        ),
        ClipPath(
          clipper: teeth,
          child: ColoredBox(
            color: Colors.white,
            child: Padding(
              padding: EdgeInsets.all(b),
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: 0,
                  minHeight: 0,
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(-_artBox.left * scale, -_artBox.top * scale),
                    child: Image.asset(asset, width: 430 * scale, height: 560 * scale, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  /// 시안의 .fold-stamp: 가로세로 .74, 테두리 6.5px(폭 43 기준), 7.2px 간격의 구멍(반지름 3)
  Widget _framed() {
    final k = width / 43;
    final h = width / .74;
    final pad = 6.5 * k;
    final teeth = PerforatedClipper(hole: 3 * k, step: 7.2 * k);
    return SizedBox(
      width: width,
      height: h,
      child: Stack(fit: StackFit.expand, children: [
        // 그림자는 구멍 모양을 따라 진다(drop-shadow)
        Transform.translate(
          offset: Offset(0, 2 * k),
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 1.5 * k, sigmaY: 1.5 * k),
            child: ClipPath(clipper: teeth, child: ColoredBox(color: Colors.black.withValues(alpha: .22))),
          ),
        ),
        ClipPath(clipper: teeth, child: const ColoredBox(color: Colors.white)),
        Padding(padding: EdgeInsets.all(pad), child: _content()),
      ]),
    );
  }

  Widget _content() {
    final c = trip.country;
    if (c != null && World.stampArt.contains(c)) return Image.asset('assets/stamps/$c.png', fit: BoxFit.cover);
    if (c != null) {
      return ColoredBox(
        color: const Color(0xFFF4F1EA),
        child: Center(child: FractionallySizedBox(widthFactor: .8, child: AspectRatio(aspectRatio: 4 / 3, child: Image.asset('assets/flags/$c.webp', fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox())))),
      );
    }
    return const ColoredBox(color: Color(0xFFF4F1EA), child: Center(child: Text('✈️')));
  }
}

/// 우표 톱니: 시안처럼 [step] 간격 격자마다 구멍. 가장자리에 걸린 구멍이 톱니가 되고
/// 안쪽 구멍은 그림에 가려진다. 간격은 가로·세로 각각 변 길이로 딱 나누어떨어지게 맞춰서
/// 네 모서리에 구멍이 하나씩 오고 톱니가 고르게 선다.
class PerforatedClipper extends CustomClipper<Path> {
  const PerforatedClipper({required this.hole, double? step, this.edgeOnly = false}) : step = step ?? hole * 2.6;
  final double hole, step;

  /// 가장자리 구멍만 낸다(안쪽을 덮는 그림이 없는 우표 그림용)
  final bool edgeOnly;

  @override
  Path getClip(Size s) {
    final p = Path()..addRect(Offset.zero & s);
    final holes = Path();
    // 가장자리와 그 바로 안쪽 줄만 있으면 된다(나머지는 그림 아래)
    final nx = math.max(1, (s.width / step).round()), ny = math.max(1, (s.height / step).round());
    final sx = s.width / nx, sy = s.height / ny;
    for (var i = 0; i <= nx; i++) {
      for (var j = 0; j <= ny; j++) {
        final inner = edgeOnly ? (i > 0 && i < nx && j > 0 && j < ny) : (i > 1 && i < nx - 1 && j > 1 && j < ny - 1);
        if (inner) continue;
        holes.addOval(Rect.fromCircle(center: Offset(i * sx, j * sy), radius: hole));
      }
    }
    return Path.combine(PathOperation.difference, p, holes);
  }

  @override
  bool shouldReclip(PerforatedClipper old) => old.hole != hole || old.step != step || old.edgeOnly != edgeOnly;
}

/// 우표를 폴더에 거는 클립
class PaperClip extends StatelessWidget {
  const PaperClip({super.key, this.height = 22});
  final double height;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(height * .4, height), painter: _ClipPainter());
}

class _ClipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.height / 30;
    canvas.scale(k);
    final p = Path()
      ..moveTo(4, 22)
      ..lineTo(4, 6)
      ..arcToPoint(const Offset(8, 6), radius: const Radius.circular(2))
      ..lineTo(8, 24)
      ..arcToPoint(const Offset(1, 24), radius: const Radius.circular(3.5))
      ..lineTo(1, 8);
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF9A9AA0));
  }

  @override
  bool shouldRepaint(_ClipPainter old) => false;
}
