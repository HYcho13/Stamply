import 'package:flutter/material.dart';

import '../l10n/lang.dart';
import '../models/models.dart';
import 'color_picker.dart';
import 'liquid_glass.dart';
import 'look.dart';
import 'trip_background.dart';
import 'motion.dart';

/// 그라데이션 스타일(선형 각도 또는 원형)
const gradientStyles = <(double, bool)>[(135, false), (180, false), (90, false), (180, true), (45, false)];

/// 그라데이션 색을 테마에 넣는다(첫 색, 두 번째 색, 그 뒤 색)
void setGradientColors(TabTheme t, List<Color> colors) {
  t.color = colors[0];
  t.color2 = colors.length > 1 ? colors[1] : colors[0];
  t.moreColors = colors.length > 2 ? colors.sublist(2) : [];
}

/// 첫 색에서 색상을 조금 돌린 어울리는 두 번째 색
Color companionColor(Color c) {
  final h = HSLColor.fromColor(c);
  return h
      .withHue((h.hue + 40) % 360)
      .withSaturation(h.saturation < .35 ? .35 : h.saturation)
      .withLightness(h.lightness > .5 ? (h.lightness - .14).clamp(.2, 1) : (h.lightness + .16).clamp(0, .8))
      .toColor();
}

/// 그라데이션 유리 팝오버(시안 이미지 4): 그라데이션 색상 + 스타일. 고를 때마다 바로 [onChanged].
Future<void> showGradientPicker(BuildContext context, {required TabTheme theme, required ValueChanged<TabTheme> onChanged, List<Color> swatches = defaultPickerSwatches}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('닫기', 'Close'),
    barrierColor: Colors.black.withValues(alpha: .14),
    transitionDuration: Motion.duration(const Duration(milliseconds: 380)),
    transitionBuilder: (c, a, _, child) => Motion.transition(a, child, () {
      final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(curved), child: child),
      );
    }),
    pageBuilder: (c, _, __) => Center(
      child: SizedBox(
        width: 312,
        child: Material(type: MaterialType.transparency, child: _GradientPanel(theme: theme, onChanged: onChanged, swatches: swatches)),
      ),
    ),
  );
}

class _GradientPanel extends StatefulWidget {
  const _GradientPanel({required this.theme, required this.onChanged, required this.swatches});
  final TabTheme theme;
  final ValueChanged<TabTheme> onChanged;
  final List<Color> swatches;
  @override
  State<_GradientPanel> createState() => _GradientPanelState();
}

class _GradientPanelState extends State<_GradientPanel> {
  late final TabTheme _t = widget.theme.copy();

  void _apply(void Function(TabTheme t) f) {
    setState(() => f(_t));
    widget.onChanged(_t.copy());
  }

  Future<void> _edit(int i) async {
    final colors = _t.gradientColors;
    final c = await showGlassColorPicker(context, colors[i], swatches: widget.swatches);
    if (c == null || !mounted) return;
    _apply((t) => setGradientColors(t, [...colors]..[i] = c));
  }

  Future<void> _add() async {
    final colors = _t.gradientColors;
    final c = await showGlassColorPicker(context, companionColor(colors.last), swatches: widget.swatches);
    if (c == null || !mounted) return;
    _apply((t) => setGradientColors(t, [...colors, c]));
  }

  @override
  Widget build(BuildContext context) {
    final colors = _t.gradientColors;
    const h = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: TripLook.ink);
    // 팝업: 리퀴드 글래스
    return LiquidGlassContainer(
      radius: 28,
      dark: false,
      tintOpacity: .8,
      reactive: false,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('그라데이션 색상', 'Gradient colors'), style: h),
        const SizedBox(height: 12),
        AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: Alignment.centerLeft,
          child: Wrap(spacing: 12, runSpacing: 10, children: [
            for (final (i, c) in colors.indexed)
              _ColorDot(
                key: ValueKey('g$i'),
                color: c,
                onTap: () => _edit(i),
                onRemove: colors.length > 2 ? () => _apply((t) => setGradientColors(t, [...colors]..removeAt(i))) : null,
              ),
            if (colors.length < TabTheme.maxGradientColors) _AddDot(onTap: _add),
          ]),
        ),
        const SizedBox(height: 20),
        Text(tr('스타일', 'Style'), style: h),
        const SizedBox(height: 12),
        Row(children: [
          for (final (i, (angle, radial)) in gradientStyles.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: _StyleTile(
                theme: _t.copy()
                  ..angle = angle
                  ..radial = radial,
                selected: _t.radial == radial && (radial || _t.angle == angle),
                onTap: () => _apply((t) => t
                  ..angle = angle
                  ..radial = radial),
              ),
            ),
          ],
        ]),
      ]),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({super.key, required this.color, required this.onTap, this.onRemove});
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(clipBehavior: Clip.none, children: [
        GestureDetector(
          onTap: onTap,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: color),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            builder: (_, c, __) => Container(
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black.withValues(alpha: .1), width: .5),
              ),
            ),
          ),
        ),
        if (onRemove != null)
          Positioned(
            right: -4,
            top: -4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: TripLook.ink, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
              ),
            ),
          ),
      ]),
    );
  }
}

/// 무지개 고리 안의 +: 색 하나 더하기
class _AddDot extends StatelessWidget {
  const _AddDot({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: rainbowSweep),
          child: Container(
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.add_rounded, size: 24, color: TripLook.ink),
          ),
        ),
      );
}

const rainbowSweep = SweepGradient(colors: [
  Color(0xFFFF3B30), Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF00C7BE), Color(0xFF007AFF), Color(0xFFAF52DE), Color(0xFFFF3B30),
]);

class _StyleTile extends StatelessWidget {
  const _StyleTile({required this.theme, required this.selected, required this.onTap});
  final TabTheme theme;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    // 고른 표시는 앱의 색 칸과 같은 진한 고리
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: 44,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? TripLook.ink : Colors.transparent, width: 2),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: gradientOf(theme),
            border: Border.all(color: Colors.black.withValues(alpha: .08), width: .5),
          ),
        ),
      ),
    );
  }
}
