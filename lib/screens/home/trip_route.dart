import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../state/trip_store.dart';
import '../schedule/editor_page.dart' show editorCurve;
import '../trip_screen.dart';
import '../../widgets/motion.dart';

/// 폴더를 누르면 폴더가 그 자리에서 화면 전체로 커지며 여행 화면(스케줄)이 된다.
/// 닫으면 같은 길을 거꾸로 돌아가 폴더 자리로 작아진다.
///
/// [from]은 화면 좌표에서 폴더 앞판의 자리. 여행 화면은 처음부터 전체 크기로 그려 두고,
/// 폴더 자리에서 시작하는 둥근 창으로 잘라 보이며 창을 키운다(컨테이너 변형).
/// 여행 이름은 [TripTitle] Hero로 폴더 아래 글자에서 화면 제목까지 이어서 날아간다.
PageRoute<void> tripRoute({required TripStore store, required Rect from}) => PageRouteBuilder<void>(
      transitionDuration: Motion.duration(tripOpenDuration),
      reverseTransitionDuration: Motion.duration(tripOpenDuration),
      pageBuilder: (context, a, s) => Motion.page(TripScope(store: store, child: const TripScreen())),
      transitionsBuilder: (context, a, s, child) => Motion.transition(
        a,
        child,
        () => _FolderOpen(
          animation: CurvedAnimation(parent: a, curve: editorCurve),
          from: from,
          child: child,
        ),
      ),
    );

const tripOpenDuration = Duration(milliseconds: 560);

class _FolderOpen extends AnimatedWidget {
  const _FolderOpen({required Animation<double> animation, required this.from, required this.child}) : super(listenable: animation);
  final Rect from;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    if (t >= 1) return child;
    final size = MediaQuery.sizeOf(context);
    final full = Offset.zero & size;
    final r = Rect.lerp(from, full, t)!;
    final radius = lerpDouble(22, 0, t)!;
    // 안의 화면은 폴더 폭에 맞춘 크기에서 제 크기로 커진다(글자가 찌그러지지 않게 같은 비율로)
    final scale = lerpDouble(from.width / size.width, 1, t)!;
    return Stack(children: [
      Positioned.fromRect(
        rect: r,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: DecoratedBox(
            // 폴더의 아크릴 판(흰 반투명)에서 화면 바탕색으로
            decoration: BoxDecoration(color: Color.lerp(Colors.white.withValues(alpha: .7), const Color(0xFFF2F2F5), t)),
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minWidth: size.width,
              maxWidth: size.width,
              minHeight: size.height,
              maxHeight: size.height,
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.topCenter,
                child: Opacity(opacity: const Interval(.12, .6).transform(t), child: child),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

/// 폴더 아래 여행 이름 ↔ 여행 화면 제목. 날아가는 동안 글자 크기와 색이 이어서 바뀐다.
class TripTitle extends StatelessWidget {
  const TripTitle({super.key, required this.tripId, required this.title, required this.style, this.textAlign = TextAlign.center});
  final String tripId, title;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => Hero(
        tag: 'trip-title-$tripId',
        curve: editorCurve,
        reverseCurve: editorCurve,
        flightShuttleBuilder: _shuttle,
        child: Text(title, style: style, textAlign: textAlign, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  static Widget _shuttle(BuildContext _, Animation<double> anim, HeroFlightDirection dir, BuildContext from, BuildContext to) {
    Text text(BuildContext c) => (c.widget as Hero).child as Text;
    // anim은 0(폴더 쪽) → 1(여행 화면 쪽). 돌아갈 때는 1 → 0으로 흐른다.
    final (small, big) = dir == HeroFlightDirection.push ? (text(from), text(to)) : (text(to), text(from));
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: anim,
        builder: (_, __) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(big.data!, maxLines: 1, style: TextStyle.lerp(small.style, big.style, anim.value)),
        ),
      ),
    );
  }
}
