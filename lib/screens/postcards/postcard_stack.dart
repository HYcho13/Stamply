import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../state/trip_store.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import '../collage/media_viewer.dart';

/// 엽서 탭: 엽서의 모든 사진·영상이 세로 3D 카드 스택으로 쌓인다.
/// 가운데 카드는 정면, 위 카드는 윗변이, 아래 카드는 아랫변이 뒤로 눕고 멀수록 Z축으로 물러난다.
class PostcardStack extends StatefulWidget {
  const PostcardStack({super.key});
  @override
  State<PostcardStack> createState() => _PostcardStackState();
}

class _Entry {
  _Entry(this.item, this.index);
  final TripItem item;
  final int index;
  MediaItem get media => item.card!.media[index];
  String get key => '${item.id}-$index';
}

class _PostcardStackState extends State<PostcardStack> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController.unbounded(vsync: this)
    ..addListener(() => setState(() => _focus = _anim.value));
  double _focus = -1;

  /// 가운데가 아닌 카드가 함께 쓰는 비율(가로 5 : 세로 4)
  static const _uniform = 5 / 4;

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _animateTo(double k, int n) {
    final target = k.clamp(0.0, (n - 1).toDouble()).roundToDouble();
    _anim.stop();
    _anim.value = _focus;
    _anim.animateTo(target, duration: Duration(milliseconds: (300 + (target - _focus).abs() * 120).clamp(300, 640).round()), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final cards = TripScope.of(context).cards;
    final entries = [for (final it in cards) for (var k = 0; k < it.card!.media.length; k++) _Entry(it, k)];
    if (entries.isEmpty) return Center(child: Text(tr('아직 쓴 엽서가 없어요', 'No postcards yet'), style: TextStyle(color: look.onBgSoft)));
    final n = entries.length;
    if (_focus < 0 || _focus > n - 1) _focus = (n - 1).toDouble();

    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight, cy = h * .46;
      // 한 화면에 5장(가운데 + 위아래 2장씩)이 들어가는 크기
      final maxW = math.min(220.0, w - 160), maxH = h * .32;
      Size fit(double aspect) {
        final cw = math.min(maxW, maxH * aspect);
        return Size(cw, cw / aspect);
      }

      // 모든 카드는 같은 비율(_uniform)로 보이고, 가운데로 올수록 원본 비율로 자연스럽게 바뀐다
      final sizes = [
        for (var i = 0; i < n; i++)
          fit(lerpDouble(_uniform, entries[i].media.aspect, Curves.easeOutCubic.transform((1 - (i - _focus).abs()).clamp(0.0, 1.0)))!),
      ];
      // 카드들은 반지름 radius인 원통(드럼) 위에 같은 간격으로 놓인다. 모든 카드가 같은 곡률을 따르므로
      // 위아래 대칭이고, 멀어질수록 같은 비율로 기울며 물러난다.
      const gap = 14.0, slotAngle = 24 * math.pi / 180;
      final hu = fit(_uniform).height;
      final radius = (hu + gap) / slotAngle;
      // 원통 둘레를 따라 잰 카드 중심 위치(가운데 카드가 원본 비율로 커지거나 줄면 이웃이 그만큼 밀린다)
      final pos = <double>[0];
      for (var i = 1; i < n; i++) {
        pos.add(pos[i - 1] + (sizes[i - 1].height + sizes[i].height) / 2 + gap);
      }
      // 끌기 감도는 크기가 바뀌어도 흔들리지 않게 같은 비율 카드 기준으로 정한다
      final step = hu + gap;
      double focusPos(double f) {
        if (n == 1) return 0;
        if (f <= 0) return pos[0] + f * (pos[1] - pos[0]);
        if (f >= n - 1) return pos[n - 1] + (f - n + 1) * (pos[n - 1] - pos[n - 2]);
        final i = f.floor();
        return pos[i] + (pos[i + 1] - pos[i]) * (f - i);
      }

      final cur = _focus.round().clamp(0, n - 1);
      final store = TripScope.read(context);
      if (store.focusMedia.value != entries[cur].media) WidgetsBinding.instance.addPostFrameCallback((_) => store.focusMedia.value = entries[cur].media);
      final fp = focusPos(_focus);
      final order = List<int>.generate(n, (i) => i)..sort((a, b) => (b - _focus).abs().compareTo((a - _focus).abs()));
      final children = <Widget>[];
      for (final i in order) {
        final theta = (pos[i] - fp) / radius;
        final at = theta.abs();
        // 가운데와 위아래 2장씩, 5장만 보인다(셋째 장은 넘어오는 동안 서서히 나타난다)
        if (at > slotAngle * 2.9) continue;
        final y = radius * math.sin(theta), z = radius * (1 - math.cos(theta));
        final m = Matrix4.identity()
          ..setEntry(3, 2, .0013)
          ..multiply(Matrix4.translationValues(0, y, z))
          ..multiply(Matrix4.rotationX(theta));
        final fade = ((slotAngle * 2.9 - at) / (slotAngle * .8)).clamp(0.0, 1.0);
        final e = entries[i], sz = sizes[i];
        children.add(Positioned(
          left: (w - sz.width) / 2,
          top: cy - sz.height / 2,
          width: sz.width,
          height: sz.height,
          child: Opacity(
            opacity: fade,
            child: Transform(
              alignment: Alignment.center,
              transform: m,
              child: GestureDetector(
                onTap: () {
                  if (i == cur) {
                    Navigator.of(context).push(mediaViewerRoute(item: e.item, index: e.index, heroPrefix: 'stack'));
                  } else {
                    _animateTo(i.toDouble(), n);
                  }
                },
                child: Hero(
                  tag: 'stack-${e.key}',
                  flightShuttleBuilder: (ctx, anim, dir, from, to) => AnimatedBuilder(
                    animation: anim,
                    // 앞으로 튀어나오는 느낌: 날아가는 동안 살짝 부풀었다 가라앉는다
                    builder: (_, child) => Transform.scale(scale: 1 + .06 * math.sin(math.pi * anim.value), child: child),
                    child: MediaView(e.media),
                  ),
                  child: MediaView(e.media),
                ),
              ),
            ),
          ),
        ));
      }
      final it = entries[cur].item;
      final labelOpacity = (1 - (_focus - cur).abs() * 3).clamp(0.0, 1.0);
      final half = sizes[cur].width / 2 + 14;

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _anim.stop(),
        onVerticalDragUpdate: (dd) => setState(() {
          var f = _focus - dd.delta.dy / step;
          if (f < 0 || f > n - 1) f = _focus - dd.delta.dy / step * .35;
          _focus = f;
        }),
        onVerticalDragEnd: (dd) => _animateTo(_focus - dd.velocity.pixelsPerSecond.dy / step * .2, n),
        // Transform으로 옮긴 카드는 Stack의 오버플로 판정에 안 잡히므로 직접 잘라 머리글을 덮지 않게 한다
        child: ClipRect(
          child: Stack(children: [
          ...children,
          Positioned(
            right: w / 2 + half,
            top: cy - 10,
            child: Opacity(opacity: labelOpacity, child: Text('${it.day.substring(5, 7)}.${it.day.substring(8, 10)}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.accent))),
          ),
          Positioned(
            left: w / 2 + half,
            top: cy - 10,
            child: Opacity(opacity: labelOpacity, child: Text(it.time, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: look.onBgSoft))),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 30,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .55), borderRadius: BorderRadius.circular(15)),
                child: Text('${cur + 1} / $n', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
        ]),
        ),
      );
    });
  }
}
