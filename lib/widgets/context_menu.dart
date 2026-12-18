import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_settings.dart';
import 'line_icon.dart';
import 'liquid_glass.dart';
import 'motion.dart';

/// iOS 빨간색(지우기처럼 되돌릴 수 없는 항목)
const contextMenuRed = Color(0xFFFF3B30);

/// 컨텍스트 메뉴의 한 줄. [value]가 같은 묶음 안의 줄 사이에는 얇은 선, 묶음 사이에는 굵은 띠가 들어간다.
class ContextMenuEntry<T> {
  const ContextMenuEntry({required this.value, required this.label, required this.icon, this.destructive = false});
  final T value;
  final String label;
  final LineIconData icon;
  final bool destructive;
}

/// iOS 파일 앱처럼 길게 누른 항목이 살짝 떠오르고, 뒤가 흐려지며, 둥근 유리 메뉴가 항목 옆에서 펼쳐진다.
///
/// [from]은 항목이 화면에 있던 자리, [preview]는 그 자리에 떠오를 항목의 모습이다(원래 항목은 부르는 쪽이 숨긴다).
/// [groups]는 묶음 목록이고, 고른 줄의 [ContextMenuEntry.value]를 돌려준다. 바깥을 누르면 null.
/// 고르는 즉시 값이 오고, 떠오른 항목이 제자리로 내려앉으면 [onClosed]가 불린다(그때 원래 항목을 다시 보인다).
Future<T?> showContextMenu<T>(
  BuildContext context, {
  required Rect from,
  required Widget preview,
  required List<List<ContextMenuEntry<T>>> groups,
  VoidCallback? onClosed,
}) {
  HapticFeedback.mediumImpact();
  final route = _ContextMenuRoute<T>(from: from, preview: preview, groups: groups);
  final result = Navigator.of(context, rootNavigator: true).push<T>(route);
  if (onClosed != null) {
    void listen(AnimationStatus s) {
      if (s != AnimationStatus.dismissed) return;
      route.animation?.removeStatusListener(listen);
      onClosed();
    }

    route.animation!.addStatusListener(listen);
  }
  return result;
}

class _ContextMenuRoute<T> extends PopupRoute<T> {
  _ContextMenuRoute({required this.from, required this.preview, required this.groups});
  final Rect from;
  final Widget preview;
  final List<List<ContextMenuEntry<T>>> groups;

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => false; // 흐린 배경이 직접 닫는다
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration => Motion.reduce ? const Duration(milliseconds: 1) : const Duration(milliseconds: 460);
  @override
  Duration get reverseTransitionDuration => Motion.reduce ? const Duration(milliseconds: 1) : const Duration(milliseconds: 280);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      // 글자 기본 모양(밑줄 없는 앱 글꼴)을 받도록 투명한 Material 위에 그린다
      Material(type: MaterialType.transparency, child: _ContextMenuLayer<T>(animation: animation, from: from, preview: preview, groups: groups));
}

class _ContextMenuLayer<T> extends StatelessWidget {
  const _ContextMenuLayer({required this.animation, required this.from, required this.preview, required this.groups});
  final Animation<double> animation;
  final Rect from;
  final Widget preview;
  final List<List<ContextMenuEntry<T>>> groups;

  static const _width = 250.0;
  static const _row = 48.0;
  static const _thick = 8.0;
  static const _gap = 12.0;
  static const _lift = 1.05;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final rows = groups.fold<int>(0, (n, g) => n + g.length);
    final menuH = rows * _row + (groups.length - 1) * _thick;

    // 떠오른 항목: 메뉴가 아래로 들어갈 자리가 없으면 항목을 위로 올린다
    final liftedH = from.height * _lift;
    final top = pad.top + 12, bottom = size.height - pad.bottom - 16;
    var dy = 0.0;
    final below = from.center.dy + liftedH / 2 + _gap + menuH <= bottom;
    final above = !below && from.center.dy - liftedH / 2 - _gap - menuH >= top;
    if (!below && !above) {
      // 둘 다 안 되면 메뉴가 들어가도록 항목을 위로 옮긴다
      final want = bottom - menuH - _gap - liftedH / 2;
      dy = math.max(top + liftedH / 2, want) - from.center.dy;
    }
    final center = from.center.translate(0, dy);
    final menuBelow = below || !above;
    final menuTop = menuBelow ? center.dy + liftedH / 2 + _gap : center.dy - liftedH / 2 - _gap - menuH;
    // 화면 왼쪽 항목은 왼쪽 끝에, 오른쪽 항목은 오른쪽 끝에 맞춘다
    final leftSide = from.center.dx < size.width / 2;
    final menuLeft = (leftSide ? from.left : from.right - _width).clamp(16.0, size.width - 16 - _width);
    final anchor = Alignment(leftSide ? -1 : 1, menuBelow ? -1 : 1);

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        final reverse = animation.status == AnimationStatus.reverse;
        // 들어올 때는 살짝 튀며 펼쳐지고, 닫힐 때는 바로 줄어든다
        final pop = reverse ? Curves.easeInCubic.flipped.transform(t) : const _Spring().transform(t);
        final ease = Curves.easeOutCubic.transform(t);
        return Stack(children: [
          // 흐린 배경: 누르면 닫힌다
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).pop(),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 22 * ease, sigmaY: 22 * ease),
                child: ColoredBox(color: Colors.black.withValues(alpha: (c.dark ? .35 : .1) * ease)),
              ),
            ),
          ),
          // 떠오른 항목
          Positioned.fromRect(
            rect: from.translate(0, dy * ease),
            child: IgnorePointer(
              child: Transform.scale(
                scale: 1 + (_lift - 1) * pop,
                child: HeroMode(enabled: false, child: preview),
              ),
            ),
          ),
          // 유리 메뉴
          Positioned(
            left: menuLeft,
            top: menuTop - (dy * (1 - ease)),
            width: _width,
            child: Opacity(
              opacity: ease.clamp(0, 1),
              child: Transform.scale(
                scale: .35 + .65 * pop,
                alignment: anchor,
                child: _Menu<T>(groups: groups, dark: c.dark),
              ),
            ),
          ),
        ]);
      },
    );
  }
}

/// 살짝 넘쳤다가 자리를 잡는 곡선(덜 감쇠된 스프링)
class _Spring extends Curve {
  const _Spring();
  @override
  double transformInternal(double t) => 1 - math.exp(-6.5 * t) * math.cos(9 * t) * (1 - t);
}

class _Menu<T> extends StatelessWidget {
  const _Menu({required this.groups, required this.dark});
  final List<List<ContextMenuEntry<T>>> groups;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final line = dark ? Colors.white.withValues(alpha: .12) : Colors.black.withValues(alpha: .1);
    final band = dark ? Colors.black.withValues(alpha: .25) : Colors.black.withValues(alpha: .06);
    return LiquidGlassContainer(
      radius: 22,
      dark: dark,
      reactive: false,
      tintOpacity: dark ? .72 : .78,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) Container(height: _ContextMenuLayer._thick, color: band),
          for (var i = 0; i < groups[g].length; i++) ...[
            if (i > 0) Container(height: .5, margin: const EdgeInsets.only(left: 16), color: line),
            _Row<T>(entry: groups[g][i], dark: dark, height: _ContextMenuLayer._row - (i > 0 ? .5 : 0)),
          ],
        ],
      ]),
    );
  }
}

class _Row<T> extends StatefulWidget {
  const _Row({required this.entry, required this.dark, required this.height});
  final ContextMenuEntry<T> entry;
  final bool dark;
  final double height;
  @override
  State<_Row<T>> createState() => _RowState<T>();
}

class _RowState<T> extends State<_Row<T>> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final ink = e.destructive ? contextMenuRed : (widget.dark ? const Color(0xFFF5F5F7) : const Color(0xFF1D1D1F));
    return Semantics(
      button: true,
      label: e.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).pop(e.value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          height: widget.height,
          color: _down ? (widget.dark ? Colors.white.withValues(alpha: .1) : Colors.black.withValues(alpha: .07)) : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(child: Text(e.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16.5, letterSpacing: -.2, color: ink))),
            const SizedBox(width: 12),
            SizedBox(width: 22, child: Center(child: LineIcon(e.icon, size: 19, color: ink))),
          ]),
        ),
      ),
    );
  }
}
