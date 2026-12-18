import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 시안의 선 아이콘(SVG)을 그대로 그린다. path·circle·rect(rx, rotate 변환), g(rotate)만 다룬다.
class LineIcon extends StatelessWidget {
  const LineIcon(this.icon, {super.key, this.size, this.color, this.strokeWidth});
  final LineIconData icon;
  final double? size;
  final Color? color;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF1D1D1F);
    final s = size ?? icon.size;
    return SizedBox(width: s, height: s * icon.vh / icon.vw, child: CustomPaint(painter: _LinePainter(icon, c, strokeWidth ?? icon.stroke)));
  }
}

class LineIconData {
  const LineIconData(this.svg, {this.vw = 22, this.vh = 22, this.stroke = 1.7, this.size = 22, this.square = false});
  final String svg;
  final double vw, vh, stroke, size;

  /// stroke-linecap이 butt인지(기본은 round)
  final bool square;
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.icon, this.color, this.stroke);
  final LineIconData icon;
  final Color color;
  final double stroke;

  static final _cache = <String, List<_Shape>>{};

  @override
  void paint(Canvas canvas, Size size) {
    final shapes = _cache.putIfAbsent(icon.svg, () => _parse(icon.svg));
    canvas.save();
    canvas.scale(size.width / icon.vw, size.height / icon.vh);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = icon.square ? StrokeCap.butt : StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    final fill = Paint()..color = color;
    for (final s in shapes) {
      final w = s.strokeWidth;
      if (s.fill != null) canvas.drawPath(s.path, s.fill == 'currentColor' ? fill : (Paint()..color = const Color(0xFFFFFFFF)));
      if (s.stroke) canvas.drawPath(s.path, w == null ? line : (Paint()..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round..color = color));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.icon != icon || old.color != color || old.stroke != stroke;
}

class _Shape {
  _Shape(this.path, {this.fill, this.stroke = true, this.strokeWidth});
  final Path path;
  final String? fill;
  final bool stroke;
  final double? strokeWidth;
}

final _tag = RegExp(r'<(path|circle|rect|ellipse|g|/g)([^>]*)>');
final _attr = RegExp(r'([\w-]+)="([^"]*)"');

List<_Shape> _parse(String svg) {
  final out = <_Shape>[];
  final groups = <Matrix4?>[];
  for (final m in _tag.allMatches(svg)) {
    final name = m.group(1)!;
    if (name == '/g') {
      if (groups.isNotEmpty) groups.removeLast();
      continue;
    }
    final a = {for (final x in _attr.allMatches(m.group(2)!)) x.group(1)!: x.group(2)!};
    if (name == 'g') {
      groups.add(_transform(a['transform']));
      continue;
    }
    double n(String k, [double d = 0]) => double.tryParse(a[k] ?? '') ?? d;
    Path p;
    switch (name) {
      case 'circle':
        p = Path()..addOval(Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')));
      case 'ellipse':
        p = Path()..addOval(Rect.fromCenter(center: Offset(n('cx'), n('cy')), width: n('rx') * 2, height: n('ry') * 2));
      case 'rect':
        p = Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')), Radius.circular(n('rx'))));
      default:
        p = parsePathData(a['d'] ?? '');
    }
    final t = _transform(a['transform']);
    if (t != null) p = p.transform(t.storage);
    for (final g in groups.reversed) {
      if (g != null) p = p.transform(g.storage);
    }
    final f = a['fill'];
    out.add(_Shape(p,
        fill: f == null || f == 'none' ? null : (f == 'currentColor' ? 'currentColor' : 'white'),
        stroke: a['stroke'] != 'none',
        strokeWidth: double.tryParse(a['stroke-width'] ?? '')));
  }
  return out;
}

Matrix4? _transform(String? t) {
  if (t == null) return null;
  final m = RegExp(r'rotate\(([-\d.]+)(?:[ ,]+([-\d.]+)[ ,]+([-\d.]+))?\)').firstMatch(t);
  if (m == null) return null;
  final a = double.parse(m.group(1)!) * math.pi / 180;
  final cx = double.tryParse(m.group(2) ?? '') ?? 0, cy = double.tryParse(m.group(3) ?? '') ?? 0;
  return Matrix4.identity()
    ..translateByDouble(cx, cy, 0, 1)
    ..rotateZ(a)
    ..translateByDouble(-cx, -cy, 0, 1);
}

/// SVG path d 문자열 → Path (M L H V C S Q T A Z, 상대 좌표 포함)
Path parsePathData(String d) {
  final p = Path();
  final tokens = RegExp(r'[MmLlHhVvCcSsQqTtAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?').allMatches(d).map((m) => m.group(0)!).toList();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
  double? lcx, lcy; // 마지막 조절점(S, T용)
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double num() => double.parse(tokens[i++]);
  int flag() {
    // 호의 플래그는 붙어 있을 수 있다("013" = 0,1,3)
    final t = tokens[i];
    if (t.length > 1 && (t.startsWith('0') || t.startsWith('1')) && !t.contains('.')) {
      tokens[i] = t.substring(1);
      return int.parse(t[0]);
    }
    i++;
    return double.parse(t).round();
  }

  while (i < tokens.length) {
    if (isCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final ox = rel ? x : 0.0, oy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = ox + num();
        y = oy + num();
        p.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = rel ? 'l' : 'L';
        lcx = null;
      case 'L':
        x = ox + num();
        y = oy + num();
        p.lineTo(x, y);
        lcx = null;
      case 'H':
        x = (rel ? x : 0) + num();
        p.lineTo(x, y);
        lcx = null;
      case 'V':
        y = (rel ? y : 0) + num();
        p.lineTo(x, y);
        lcx = null;
      case 'C':
        final x1 = ox + num(), y1 = oy + num(), x2 = ox + num(), y2 = oy + num();
        x = ox + num();
        y = oy + num();
        p.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
      case 'S':
        final x1 = lcx == null ? x : 2 * x - lcx, y1 = lcx == null ? y : 2 * y - lcy!;
        final x2 = ox + num(), y2 = oy + num();
        x = ox + num();
        y = oy + num();
        p.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
      case 'Q':
        final x1 = ox + num(), y1 = oy + num();
        x = ox + num();
        y = oy + num();
        p.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
      case 'T':
        final x1 = lcx == null ? x : 2 * x - lcx, y1 = lcx == null ? y : 2 * y - lcy!;
        x = ox + num();
        y = oy + num();
        p.quadraticBezierTo(x1, y1, x, y);
        lcx = x1;
        lcy = y1;
      case 'A':
        final rx = num(), ry = num(), rot = num();
        final large = flag() == 1, sweep = flag() == 1;
        x = ox + num();
        y = oy + num();
        p.arcToPoint(Offset(x, y), radius: Radius.elliptical(rx, ry), rotation: rot, largeArc: large, clockwise: sweep);
        lcx = null;
      case 'Z':
        p.close();
        x = sx;
        y = sy;
        lcx = null;
      default:
        i++;
    }
  }
  return p;
}

/// 시안에서 쓰는 아이콘들
class LineIcons {
  // 헤더·탭(18 기준)
  static const back = LineIconData('<path d="M10 2 2 10l8 8" stroke-width="2.2"/>', vw: 12, vh: 20, size: 12);
  static const schedule = LineIconData('<circle cx="3.5" cy="4.5" r="1.1" fill="currentColor" stroke="none"/><circle cx="3.5" cy="9" r="1.1" fill="currentColor" stroke="none"/><circle cx="3.5" cy="13.5" r="1.1" fill="currentColor" stroke="none"/><path d="M7 4.5h8M7 9h8M7 13.5h5.5"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const collage = LineIconData('<rect x="1.8" y="2.6" width="8" height="8" rx="1.6" transform="rotate(-9 5.8 6.6)"/><rect x="8.2" y="7.2" width="8" height="8" rx="1.6" transform="rotate(8 12.2 11.2)"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const postcards = LineIconData('<rect x="1.8" y="5.5" width="14.4" height="10" rx="2"/><path d="M4 3h10"/><rect x="11.2" y="7.8" width="2.8" height="3.3" rx=".5"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const sliders = LineIconData('<path d="M2.5 4.5h13M2.5 9h13M2.5 13.5h13"/><circle cx="6" cy="4.5" r="1.8" fill="white"/><circle cx="12" cy="9" r="1.8" fill="white"/><circle cx="8" cy="13.5" r="1.8" fill="white"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const add = LineIconData('<path d="M11 3v16M3 11h16"/>', stroke: 2.2);
  static const plus18 = LineIconData('<path d="M9 3v12M3 9h12"/>', vw: 18, vh: 18, stroke: 2.2, size: 18);
  static const search = LineIconData('<circle cx="7.8" cy="7.8" r="5.3"/><path d="m11.8 11.8 4 4"/>', vw: 18, vh: 18, stroke: 2, size: 18);
  static const folder = LineIconData('<path d="M2 6.2V14a1.5 1.5 0 0 0 1.5 1.5h11A1.5 1.5 0 0 0 16 14V7.5A1.5 1.5 0 0 0 14.5 6H9L7.4 4H3.5A1.5 1.5 0 0 0 2 5.5z"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const globe = LineIconData('<circle cx="9" cy="9" r="7"/><path d="M2 9h14M9 2c2.2 2.2 2.2 11.8 0 14M9 2C6.8 4.2 6.8 13.8 9 16"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const user = LineIconData('<circle cx="9" cy="6.3" r="3"/><path d="M3 15.5c.8-3 3.2-4.5 6-4.5s5.2 1.5 6 4.5"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const fit = LineIconData('<path d="M2.5 6.5v-4h4M15.5 6.5v-4h-4M2.5 11.5v4h4M15.5 11.5v4h-4"/>', vw: 18, vh: 18, stroke: 1.7, size: 18);
  static const pencil = LineIconData('<path d="M3 15l1-4L12.5 2.5a1.4 1.4 0 0 1 2 2L6 13z"/>', vw: 18, vh: 18, stroke: 1.7, size: 18);
  static const editProfile = LineIconData('<path d="M11.5 3.5 14.5 6.5M3 15l.7-3.3L12.2 3.2a1.5 1.5 0 0 1 2.1 0l.5.5a1.5 1.5 0 0 1 0 2.1L6.3 14.3z"/>', vw: 18, vh: 18, stroke: 1.6, size: 18);
  static const chevron = LineIconData('<path d="M1.5 1.5 7 7l-5.5 5.5"/>', vw: 8, vh: 14, stroke: 1.8, size: 8);
  static const save18 = LineIconData('<path d="M9 2.5v9.5M5 8.5l4 4 4-4M2.8 13v1.6A1.4 1.4 0 0 0 4.2 16h9.6a1.4 1.4 0 0 0 1.4-1.4V13"/>', vw: 18, vh: 18, stroke: 1.8, size: 18);
  static const close18 = LineIconData('<path d="M4 4l10 10M14 4 4 14"/>', vw: 18, vh: 18, stroke: 1.8, size: 18);
  static const close16 = LineIconData('<path d="M3 3l10 10M13 3 3 13"/>', vw: 16, vh: 16, stroke: 2, size: 16);
  static const done = LineIconData('<path d="m4 10.5 4 4 8-9"/>', vw: 20, vh: 20, stroke: 2.2, size: 20);
  static const drop = LineIconData('<path d="M3 5l4 4 4-4"/>', vw: 14, vh: 14, stroke: 1.8, size: 14);
  static const pin = LineIconData('<path d="M5.5 12.2s4.3-4 4.3-7.1A4.3 4.3 0 0 0 1.2 5.1c0 3.1 4.3 7.1 4.3 7.1Z" stroke-width="1.3"/><circle cx="5.5" cy="5.1" r="1.4" fill="currentColor" stroke="none"/>', vw: 11, vh: 13, size: 11);

  // 콜라주 보기·꾸미기(22 기준)
  static const lmCollage = LineIconData('<rect x="3" y="4" width="8" height="10" rx="2" transform="rotate(-8 7 9)"/><rect x="11" y="8" width="8" height="10" rx="2" transform="rotate(7 15 13)"/>');
  static const lmDays = LineIconData('<rect x="4" y="9" width="14" height="9" rx="2"/><path d="M6 6h10M8 3.5h6"/>');
  static const play = LineIconData('<path d="M7 4.8v12.4a.8.8 0 0 0 1.2.7l10-6.2a.8.8 0 0 0 0-1.4l-10-6.2A.8.8 0 0 0 7 4.8z"/>');
  static const lmMap = LineIconData('<path d="M3.5 6.2l4.8-2.2 5.4 2.2 4.8-2.2v11.8l-4.8 2.2-5.4-2.2-4.8 2.2z"/><path d="M8.3 4v11.8M13.7 6.2V18"/>');
  static const expand = LineIconData('<path d="M13 3.5h5.5V9M9 18.5H3.5V13M18.5 3.5 13 9M3.5 18.5 9 13"/>');
  static const collapse = LineIconData('<path d="M18.5 9H13V3.5M3.5 13H9v5.5M13 9l5.5-5.5M9 13l-5.5 5.5"/>');
  static const lmGrid = LineIconData('<rect x="3.5" y="3.5" width="6" height="6" rx="1.5"/><rect x="12.5" y="3.5" width="6" height="6" rx="1.5"/><rect x="3.5" y="12.5" width="6" height="6" rx="1.5"/><rect x="12.5" y="12.5" width="6" height="6" rx="1.5"/>');
  static const text = LineIconData('<path d="M5 5V3.5h12V5M11 3.5v15M8 18.5h6"/>');
  static const draw = LineIconData('<path d="M4 18c2 0 3-1 3-3s1.5-3 3-3L17 5a2 2 0 013 3l-7 7c0 1.5-1 3-3 3-2 0-3 2-6 2z"/>');
  static const sticker = LineIconData('<circle cx="11" cy="11" r="8"/><path d="M7.5 12.5a4 4 0 007 0"/><path d="M8.5 8.5v1M13.5 8.5v1"/>');
  static const check = LineIconData('<path d="M4 11.5l4.5 4.5L18 6"/>', stroke: 2);
  static const photo = LineIconData('<rect x="3" y="4" width="16" height="14" rx="2.5"/><circle cx="8" cy="9" r="1.5"/><path d="M3 15l5-4 4 3 3-2 4 3"/>');
  static const star = LineIconData('<path d="M11 3l2.4 5 5.4.7-4 3.8 1 5.4L11 15l-4.8 2.9 1-5.4-4-3.8 5.4-.7z"/>');
  static const music = LineIconData('<path d="M8 16V5l9-2v11"/><circle cx="6" cy="16" r="2"/><circle cx="15" cy="14" r="2"/>');
  static const undo = LineIconData('<path d="M8 6L4 10l4 4"/><path d="M4 10h9a5 5 0 010 10h-3"/>');
  static const front = LineIconData('<path d="M5 4h12M11 18V8M6.5 12.5L11 8l4.5 4.5"/>');
  static const up = LineIconData('<path d="M11 18V6M6 11l5-5 5 5"/>');
  static const down = LineIconData('<path d="M11 4v12M6 11l5 5 5-5"/>');
  static const toBack = LineIconData('<path d="M5 18h12M11 4v10M6.5 9.5L11 14l4.5-4.5"/>');
  static const cut = LineIconData('<path d="M4 8V4h4M14 4h4v4M18 14v4h-4M8 18H4v-4"/><circle cx="11" cy="11" r="2.5"/>');
  static const crumple = LineIconData('<path d="M4 6l4-2 4 2 4-2 2 3-2 4 2 4-4 2-4-2-4 2-2-4 2-4z"/>');
  static const share = LineIconData('<path d="M11 2.5v11M7 6.5l4-4 4 4M7.5 9.5H6a1.5 1.5 0 0 0-1.5 1.5v7A1.5 1.5 0 0 0 6 19.5h10a1.5 1.5 0 0 0 1.5-1.5v-7A1.5 1.5 0 0 0 16 9.5h-1.5"/>');
  static const trash = LineIconData('<path d="M5 7h12M9 7V4h4v3M7 7l1 11h6l1-11"/>');
  static const tape = LineIconData('<path d="M3 8l2 1.5L3 11l2 1.5L3 14h16l-2-1.5L19 11l-2-1.5L19 8z"/>');
  static const plus = LineIconData('<path d="M11 4v14M4 11h14"/>');
  static const sPixel = LineIconData('<path d="M3.5 2.0L9.5 2.0L9.5 5.0L12.5 5.0L12.5 2.0L18.5 2.0L18.5 5.0L21.5 5.0L21.5 11.0L18.5 11.0L18.5 14.0L15.5 14.0L15.5 17.0L12.5 17.0L12.5 20.0L9.5 20.0L9.5 17.0L6.5 17.0L6.5 14.0L3.5 14.0L3.5 11.0L0.5 11.0L0.5 5.0L3.5 5.0Z"/>');
  static const sHeart = LineIconData('<path d="M11 18.6 4.4 12.1C2.5 10.2 2.7 7 5 5.7c2-1.1 4.2-.3 6 2 1.8-2.3 4-3.1 6-2 2.3 1.3 2.5 4.5.6 6.4z"/>');
  static const reset = LineIconData('<path d="M4 11a7 7 0 107-7H7M7 1L4 4l3 3"/>');
  static const pinBig = LineIconData('<path d="M11 19s6-5.5 6-10a6 6 0 00-12 0c0 4.5 6 10 6 10z"/><circle cx="11" cy="9" r="2"/>');
  static const clock = LineIconData('<circle cx="11" cy="11" r="8"/><path d="M11 6.5V11l3 2"/>');
  static const sun = LineIconData('<circle cx="11" cy="11" r="3.5"/><path d="M11 2.5v2M11 17.5v2M2.5 11h2M17.5 11h2M5 5l1.4 1.4M15.6 15.6L17 17M17 5l-1.4 1.4M6.4 15.6L5 17"/>');
}
