
import 'package:flutter/material.dart';
import '../widgets/glass.dart';

import 'look.dart';

/// 투명도를 높인 유리 시간 알약. 선택되면 포인트 색 테두리.
class TimePill extends StatelessWidget {
  const TimePill({super.key, required this.time, this.selected = false, this.big = false});
  final String time;
  final bool selected;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final w = big ? 84.0 : 66.0, h = big ? 48.0 : 46.0;
    final empty = time.isEmpty;
    final onDarkBg = look.dark && !big;
    final fg = empty
        ? (onDarkBg ? Colors.white.withValues(alpha: .55) : TripLook.ink3)
        : (onDarkBg ? const Color(0xFFF5F5F7) : (selected || big ? TripLook.ink : TripLook.ink2));
    return SizedBox(
      width: w,
      height: h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(h / 2),
        child: BackdropFilter(
          filter: glassFilter(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(h / 2),
              color: Colors.white.withValues(alpha: selected || big ? (onDarkBg ? .2 : .5) : (onDarkBg ? .14 : .26)),
              border: Border.all(
                color: selected || big ? look.accent : Colors.white.withValues(alpha: onDarkBg ? .28 : .55),
                width: selected || big ? 1.5 : 1,
              ),
            ),
            child: Text(empty ? '--:--' : time,
                style: TextStyle(fontSize: big ? 17 : 14, fontWeight: FontWeight.w600, color: fg, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
      ),
    );
  }
}
