import 'package:flutter/material.dart';

/// 애플 스타일 슬라이더: 가는 둥근 막대(지난 쪽은 검정, 다크는 흰색), 그림자 진 흰 손잡이, 눌림 물결 없음.
/// 앱 테마에 넣어 모든 [Slider]가 같은 모양이 된다.
SliderThemeData appleSliderTheme({required bool dark, Color? active}) => SliderThemeData(
      trackHeight: 4,
      activeTrackColor: active ?? (dark ? const Color(0xFFF5F5F7) : const Color(0xFF1D1D1F)),
      inactiveTrackColor: dark ? Colors.white.withValues(alpha: .18) : Colors.black.withValues(alpha: .1),
      disabledActiveTrackColor: dark ? Colors.white24 : Colors.black26,
      thumbColor: Colors.white,
      overlayColor: Colors.transparent,
      overlayShape: SliderComponentShape.noOverlay,
      thumbShape: const AppleSliderThumb(),
      trackShape: const RoundedRectSliderTrackShape(),
      activeTickMarkColor: Colors.transparent,
      inactiveTickMarkColor: Colors.transparent,
      showValueIndicator: ShowValueIndicator.never,
    );

/// 흰 동그라미 손잡이 + 부드러운 그림자 + 머리카락 테두리(iOS UISlider 손잡이)
class AppleSliderThumb extends SliderComponentShape {
  const AppleSliderThumb({this.radius = 13});
  final double radius;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final c = context.canvas;
    final r = radius * (1 + .06 * activationAnimation.value);
    c.drawCircle(center.translate(0, 2), r, Paint()
      ..color = Colors.black.withValues(alpha: .16)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    c.drawCircle(center.translate(0, .5), r, Paint()..color = Colors.black.withValues(alpha: .06));
    c.drawCircle(center, r, Paint()..color = sliderTheme.thumbColor ?? Colors.white);
    c.drawCircle(center, r - .25, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .5
      ..color = Colors.black.withValues(alpha: .06));
  }
}
