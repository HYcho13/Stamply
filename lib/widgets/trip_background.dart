import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/media_files.dart';
import '../services/palette.dart';
import 'media_view.dart';
import 'motion.dart';

/// 탭 배경: 기본 / 색상(+그라데이션) / 이미지(+블러) / 엽서 / 프리셋(격자·종이·칠판·자동 추출).
/// [photos]는 엽서 배경과 자동 추출에 쓰는 그 여행의 사진. [appDark]면 기본 배경이 어두워진다.
class TripBackground extends StatelessWidget {
  const TripBackground({super.key, required this.theme, this.photos = const [], this.focus, this.dim = false, this.appDark = false, this.gridOffset = Offset.zero, this.gridScale = 1});

  /// 엽서 배경에 크게 깔 사진(없으면 여행 사진 중 첫 장)
  final MediaItem? focus;

  /// 엽서 탭에서는 배경을 조금 더 어둡게
  final bool dim;
  final TabTheme theme;
  final List<MediaItem> photos;
  final bool appDark;

  /// 콜라주 격자 배경이 캔버스와 같이 움직이도록
  final Offset gridOffset;
  final double gridScale;

  @override
  Widget build(BuildContext context) {
    final base = appDark ? const Color(0xFF111114) : const Color(0xFFF2F2F5);
    switch (theme.mode) {
      case BgMode.color:
        if (theme.hasGradient) {
          return AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(gradient: gradientOf(theme)),
          );
        }
        return AnimatedContainer(duration: const Duration(milliseconds: 350), color: theme.color);
      case BgMode.image when theme.imagePath != null:
        return ClipRect(
          child: Transform.scale(
            scale: 1.12, // 블러 가장자리가 보이지 않도록
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: theme.blur, sigmaY: theme.blur, tileMode: TileMode.mirror),
              child: Image.file(File(MediaFiles.instance.resolve(theme.imagePath!)), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
            ),
          ),
        );
      case BgMode.cards:
        return _CardsBackground(photo: focus ?? photos.where((m) => !m.isVideo).firstOrNull, blur: theme.blur, dim: dim);
      case BgMode.preset:
        return switch (theme.preset) {
          BgPreset.grid => CustomPaint(painter: GridPaperPainter(dark: appDark, offset: gridOffset, scale: gridScale), child: const SizedBox.expand()),
          BgPreset.paper => const _Noisy(base: Color(0xFFF2E9D8), grain: Color(0xFF6B5438), vignette: Color(0x388C693C), dark: false),
          BgPreset.board => const _Noisy(base: Color(0xFF2B3A35), grain: Colors.white, vignette: Color(0x61000000), dark: true),
          BgPreset.auto => _MeshBackground(photos: photos),
        };
      default:
        return ColoredBox(color: base);
    }
  }
}

/// 격자(모눈) 종이
class GridPaperPainter extends CustomPainter {
  GridPaperPainter({this.dark = false, this.offset = Offset.zero, this.scale = 1});
  final bool dark;
  final Offset offset;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = dark ? const Color(0xFF16161A) : const Color(0xFFF6F6F4));
    final p = Paint()
      ..color = dark ? Colors.white.withValues(alpha: .07) : Colors.black.withValues(alpha: .07)
      ..strokeWidth = 1;
    final g = math.max(8.0, 32 * scale);
    final ox = offset.dx % g, oy = offset.dy % g;
    for (double x = ox; x < size.width; x += g) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = oy; y < size.height; y += g) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(GridPaperPainter old) => old.dark != dark || old.offset != offset || old.scale != scale;
}

/// 종이 질감·칠판: 바탕색 + 고운 알갱이 + 가장자리 어둡게
class _Noisy extends StatelessWidget {
  const _Noisy({required this.base, required this.grain, required this.vignette, required this.dark});
  final Color base, grain, vignette;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: base),
      RepaintBoundary(child: CustomPaint(painter: _GrainPainter(grain, dark))),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: const Alignment(0, -.2), radius: 1.05, colors: [Colors.transparent, vignette], stops: const [.55, 1]),
        ),
      ),
    ]);
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter(this.color, this.dark);
  final Color color;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final p = Paint();
    final n = (size.width * size.height / 70).round();
    for (var i = 0; i < n; i++) {
      p.color = color.withValues(alpha: r.nextDouble() * (dark ? .07 : .09));
      canvas.drawRect(Rect.fromLTWH(r.nextDouble() * size.width, r.nextDouble() * size.height, 1.2, 1.2), p);
    }
    // 칠판의 분필 자국, 종이의 얼룩
    for (var i = 0; i < 5; i++) {
      final c = Offset(r.nextDouble() * size.width, r.nextDouble() * size.height);
      canvas.drawCircle(
          c,
          size.width * (.25 + r.nextDouble() * .25),
          Paint()
            ..shader = RadialGradient(colors: [color.withValues(alpha: dark ? .05 : .04), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: size.width * .5)));
    }
  }

  @override
  bool shouldRepaint(_GrainPainter old) => old.color != color;
}

/// 엽서 배경(시안의 .card-bg): 고른 일정·엽서의 사진 한 장을 화면 가득, 바뀌면 천천히 겹쳐 바뀐다.
/// 위에 어두운 막(.3, 엽서 탭은 .34)을 덮어 글자가 밝게 보인다.
class _CardsBackground extends StatelessWidget {
  const _CardsBackground({required this.photo, required this.blur, required this.dim});
  final MediaItem? photo;
  final double blur;
  final bool dim;
  @override
  Widget build(BuildContext context) {
    final p = photo;
    return ClipRect(
      child: Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Color(0xFF28282C)),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 800),
          child: p == null
              ? const SizedBox.expand(key: ValueKey('none'))
              : Transform.scale(
                  key: ValueKey(p.path),
                  scale: 1.1,
                  child: blur > 0
                      ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.mirror), child: MediaView(p))
                      : MediaView(p),
                ),
        ),
        ColoredBox(color: const Color(0xFF0A0A0E).withValues(alpha: dim ? .34 : .3)),
      ]),
    );
  }
}

/// 자동 추출: 엽서 대표색 4~5개가 크게 번져 천천히 떠다니는 메시 그라데이션
class _MeshBackground extends StatefulWidget {
  const _MeshBackground({required this.photos});
  final List<MediaItem> photos;
  @override
  State<_MeshBackground> createState() => _MeshBackgroundState();
}

class _MeshBackgroundState extends State<_MeshBackground> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 40));
  List<Color> _cols = const [Color(0xFFCFE0FF), Color(0xFFFFD6E6), Color(0xFFD4F3E4), Color(0xFFFFE7B8)];

  @override
  void initState() {
    super.initState();
    Palette.mesh(widget.photos).then((c) {
      if (mounted) setState(() => _cols = c);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.loop(_t, context); // 모션 줄이기면 멈춘다
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30, tileMode: TileMode.clamp),
        child: AnimatedBuilder(animation: _t, builder: (_, __) => CustomPaint(painter: _MeshPainter(_cols, _t.value * 40), child: const SizedBox.expand())),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  _MeshPainter(this.cols, this.s);
  final List<Color> cols;
  final double s;
  static const _a = [(.2, .16), (.84, .3), (.26, .62), (.8, .84), (.52, .42)];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final base = cols.fold<List<double>>([0, 0, 0], (a, c) => [a[0] + c.r / cols.length, a[1] + c.g / cols.length, a[2] + c.b / cols.length]);
    canvas.drawRect(Offset.zero & size, Paint()..color = Color.from(alpha: 1, red: base[0] + (1 - base[0]) * .7, green: base[1] + (1 - base[1]) * .7, blue: base[2] + (1 - base[2]) * .7));
    for (var i = 0; i < 5; i++) {
      final c = cols[i % cols.length];
      final a = _a[i];
      final x = (a.$1 + .14 * math.sin(s * .31 + i * 1.9)) * w, y = (a.$2 + .1 * math.cos(s * .27 + i * 2.3)) * h;
      final r = math.max(w, h) * (.55 + .08 * math.sin(s * .4 + i));
      canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..shader = RadialGradient(colors: [c.withValues(alpha: .95), c.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)));
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) => true;
}

/// 색상 배경의 그라데이션(선형은 각도, 원형은 가운데에서 바깥으로)
Gradient gradientOf(TabTheme t) {
  final colors = t.gradientColors;
  if (t.radial) return RadialGradient(radius: 1.15, colors: colors);
  final (a, b) = t.gradientEnds;
  return LinearGradient(begin: a, end: b, colors: colors);
}
