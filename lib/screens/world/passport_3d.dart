import 'package:flutter/material.dart';

import '../../state/app_settings.dart';
import 'passport.dart';

/// 세계지도 탭 선반 위의 입체 여권: 앞 커버, 책등, 종이 덩어리(오른쪽·위·아래 옆면), 뒤 커버로 된 상자.
/// [rx]·[ry]는 기울기(라디안). 면을 뒤에서 앞 순서로 그려 가려지는 면이 저절로 숨는다.
class Passport3D extends StatelessWidget {
  const Passport3D({super.key, required this.cover, required this.width, this.rx = 0, this.ry = 0});
  final PassportCover cover;
  final double width;
  final double rx, ry;

  static const aspect = 270 / 200;

  @override
  Widget build(BuildContext context) {
    final w = width, h = width * aspect, t = width * 16 / 200;
    // 뷰: 가운데를 축으로 X·Y 회전, 원근 800
    Matrix4 view() => Matrix4.identity()
      ..translateByDouble(w / 2, h / 2, 0, 1)
      ..multiply(_persp(1 / 650))
      ..rotateX(rx)
      ..rotateY(ry)
      ..translateByDouble(-w / 2, -h / 2, 0, 1);

    Widget face(Matrix4 m, Widget child) => Positioned(left: 0, top: 0, child: Transform(transform: view()..multiply(m), child: child));

    final side = cover.side;
    final dark = Color.lerp(side, Colors.black, .35)!;
    // 둘레의 각 면(아래 → 위 순서로 그림)
    final shine = Alignment(-ry * 2.2, -.6 + rx * 2);
    return SizedBox(
      width: w,
      height: h,
      child: Stack(clipBehavior: Clip.none, children: [
        // 바닥 그림자: 기울기를 따라 조금 밀린다 (다크 모드에선 검은 덩어리로 보여서 그리지 않는다)
        if (!AppColors.of(context).dark)
          Positioned(
            left: w * .08 + ry * 40,
            right: w * .08 - ry * 40,
            bottom: -h * .06,
            height: h * .12,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(Radius.elliptical(w, h * .06)),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .32), blurRadius: 26, spreadRadius: -4)],
              ),
            ),
          ),
        // 뒤 커버·책등·옆면: 앞 커버와 같은 행렬로 꼭짓점을 투영해 다각형으로 그린다.
        // (보이지 않는 면은 앞 커버 안쪽으로 투영돼 앞 커버에 가려진다)
        Positioned.fill(child: CustomPaint(painter: _BoxPainter(view(), w, h, t, side, dark))),
        // 앞 커버 + 빛 반사(기울기를 따라 움직임)
        face(
          Matrix4.identity()..translateByDouble(0, 0, -t / 2, 1),
          SizedBox(
            width: w,
            height: h,
            child: Stack(fit: StackFit.expand, children: [
              PassportCoverView(cover: cover, shadow: false),
              IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(w * .035),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: shine,
                        radius: .9,
                        colors: [Colors.white.withValues(alpha: .16), Colors.white.withValues(alpha: 0)],
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter(this.m, this.w, this.h, this.t, this.side, this.dark);
  final Matrix4 m;
  final double w, h, t;
  final Color side, dark;

  Offset _p(double x, double y, double z) {
    final s = m.storage;
    final px = s[0] * x + s[4] * y + s[8] * z + s[12];
    final py = s[1] * x + s[5] * y + s[9] * z + s[13];
    final pw = s[3] * x + s[7] * y + s[11] * z + s[15];
    return Offset(px / pw, py / pw);
  }

  Path _quad(List<Offset> q) => Path()..addPolygon(q, true);

  @override
  void paint(Canvas canvas, Size size) {
    final f = -t / 2, b = t / 2; // 앞(가까운 쪽) z, 뒤 z
    const inset = 1.5; // 둥근 모서리 안쪽으로 살짝
    final x0 = inset, x1 = w - inset, y0 = inset, y1 = h - inset;
    // 뒤 커버
    canvas.drawPath(_quad([_p(x0, y0, b), _p(x1, y0, b), _p(x1, y1, b), _p(x0, y1, b)]), Paint()..color = dark);
    final faces = <(List<Offset>, Paint)>[
      // 책등(왼쪽)
      ([_p(x0, y0, f), _p(x0, y0, b), _p(x0, y1, b), _p(x0, y1, f)], Paint()..color = dark),
      // 오른쪽(종이 덩어리를 덮는 커버 끝)
      ([_p(x1, y0, f), _p(x1, y0, b), _p(x1, y1, b), _p(x1, y1, f)], Paint()..color = Color.lerp(side, Colors.black, .2)!),
      // 위·아래
      ([_p(x0, y0, f), _p(x1, y0, f), _p(x1, y0, b), _p(x0, y0, b)], Paint()..color = Color.lerp(side, Colors.white, .08)!),
      ([_p(x0, y1, f), _p(x1, y1, f), _p(x1, y1, b), _p(x0, y1, b)], Paint()..color = Color.lerp(side, Colors.black, .32)!),
    ];
    for (final (i, (q, paint)) in faces.indexed) {
      canvas.drawPath(_quad(q), paint);
      if (i == 0) continue; // 책등은 커버만
      // 가운데로 종이 장이 살짝 보이는 크림색 띠
      Offset mid(Offset a, Offset c, double k) => Offset.lerp(a, c, k)!;
      final band = [mid(q[0], q[1], .3), mid(q[0], q[1], .7), mid(q[3], q[2], .7), mid(q[3], q[2], .3)];
      canvas.drawPath(_quad(band), Paint()..color = const Color(0xFFE6E0CF).withValues(alpha: .7));
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) => old.m != m || old.side != side;
}

/// 원근 행렬. 가운데로 옮긴 뒤 곱해야 소실점이 그 점이 된다(setEntry로 바로 넣으면 왼쪽 위가 소실점이 된다).
Matrix4 _persp(double v) => Matrix4.identity()..setEntry(3, 2, v);
