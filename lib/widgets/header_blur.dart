import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 머리글 아래로 지나가는 사진을 흐리게: 위 [solid]까지는 가득 흐리고, 그 아래로는 서서히 선명해진다.
/// 크기는 부모가 정한다(보통 머리글 높이 + 페이드 구간).
class HeaderBlur extends StatelessWidget {
  const HeaderBlur({super.key, required this.solid, this.sigma = 14, this.tint = Colors.white});

  /// 가득 흐린 구간의 높이(그 아래는 페이드)
  final double solid;
  final double sigma;

  /// 글자가 잘 읽히도록 살짝 덮는 색
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      final stop = h <= 0 ? 1.0 : (solid / h).clamp(0.0, 1.0);
      return ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0, stop * .82, 1],
        ).createShader(r),
        child: ClipRect(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.clamp),
            child: ColoredBox(color: tint.withValues(alpha: .18), child: const SizedBox.expand()),
          ),
        ),
      );
    });
  }
}
