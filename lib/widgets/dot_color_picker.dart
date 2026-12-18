import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import 'color_picker.dart';

/// 작은 색 단추(예전 여권 세계지도의 색 단추와 같은 모양): 흰 동그라미 안에 지금 색 점.
/// 누르면 유리 색 고르기 창이 바로 뜨고, 고르는 동안 [onPreview]로 색이 바로 전해진다. 창 위쪽 빠른 색 다섯 칸이 색 줄 역할을 한다.
/// [scale]은 크기 배율: 1이면 여권 속지 크기(단추 14).
class DotColorPicker extends StatelessWidget {
  const DotColorPicker({
    super.key,
    required this.current,
    required this.swatches,
    required this.onPick,
    this.label,
    this.scale = 1,
    this.bottom = true,
    this.shown,
    this.onPreview,
  });

  /// 창에서 색을 고르는 동안 바로 불린다(미리보기용). 창이 닫히면 null로 한 번 더 불린다.
  final ValueChanged<Color?>? onPreview;

  /// 고른 색(창을 열 때의 색)
  final Color current;

  /// 단추 점에 보일 색(화면에 실제로 쓰이는 색이 고른 색과 다를 때). 없으면 [current]
  final Color? shown;

  /// 창 위쪽 빠른 색(다섯 칸까지)
  final List<Color> swatches;
  final ValueChanged<Color> onPick;
  final String? label;
  final double scale;

  /// 창을 화면 아래쪽에 띄울지
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final k = scale;
    return Semantics(
      button: true,
      label: label ?? tr('색 고르기', 'Pick a color'),
      child: GestureDetector(
        onTap: () async {
          final c = await showGlassColorPicker(context, current, title: label, swatches: swatches, alpha: false, bottom: bottom, onChanged: onPreview);
          if (c != null) onPick(c);
          onPreview?.call(null);
        },
        child: Container(
          width: 14 * k,
          height: 14 * k,
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 2 * k)]),
          child: Center(child: Container(width: 7 * k, height: 7 * k, decoration: BoxDecoration(color: shown ?? current, shape: BoxShape.circle))),
        ),
      ),
    );
  }
}
