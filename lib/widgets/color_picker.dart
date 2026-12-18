import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'liquid_glass.dart';
import 'look.dart';
import 'motion.dart';

import '../l10n/lang.dart';

/// 유리 팝오버 색 고르기(시안 이미지 1): 위에 지금 색과 빠른 색, 가운데 채도·밝기 판과
/// 세로 색상 띠·투명도 띠, 아래에 #코드와 RGB 칸. 바깥을 누르면 고른 색으로 닫힌다.
/// 뒤로 가기로 닫으면 null. [onChanged]는 고르는 동안 색이 바뀔 때마다 불린다.
Future<Color?> showGlassColorPicker(
  BuildContext context,
  Color initial, {
  String? title,
  List<Color> swatches = defaultPickerSwatches,
  bool alpha = true,
  bool bottom = false,
  ValueChanged<Color>? onChanged,
}) {
  return showGeneralDialog<Color>(
    context: context,
    barrierDismissible: false,
    barrierLabel: title ?? tr('색 고르기', 'Pick a color'),
    barrierColor: Colors.black.withValues(alpha: .14),
    transitionDuration: Motion.duration(const Duration(milliseconds: 380)),
    transitionBuilder: (c, a, _, child) => Motion.transition(a, child, () {
      final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      // 아래에 놓일 때는 아래에서 살짝 떠오르고, 가운데일 때는 제자리에서 커진다
      if (bottom) {
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: Tween(begin: const Offset(0, .12), end: Offset.zero).animate(curved), child: child),
        );
      }
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(curved), child: child),
      );
    }),
    pageBuilder: (c, _, __) => Material(
      type: MaterialType.transparency,
      child: _Picker(initial: initial, swatches: swatches, alpha: alpha, bottom: bottom, onChanged: onChanged),
    ),
  );
}

const defaultPickerSwatches = <Color>[Color(0xFFAF52DE), Color(0xFF000000), Color(0xFFFFFFFF), Color(0xFFC7C7CC), Color(0xFFD1D1D6)];

String colorHex(Color c) => (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

class _Picker extends StatefulWidget {
  const _Picker({required this.initial, required this.swatches, required this.alpha, this.bottom = false, this.onChanged});

  /// 색이 바뀔 때마다(끄는 중에도) 불린다
  final ValueChanged<Color>? onChanged;
  final Color initial;
  final List<Color> swatches;
  final bool alpha;

  /// 화면 아래쪽에 띄울지(포인트 색 고르기)
  final bool bottom;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSVColor _c = HSVColor.fromColor(widget.alpha ? widget.initial : widget.initial.withValues(alpha: 1));

  /// 판을 끄는 동안은 손을 바로 따라가고, 빠른 색·코드 입력 때만 손잡이가 미끄러진다
  bool _glide = false;

  late final _hex = TextEditingController();
  late final _rgb = [TextEditingController(), TextEditingController(), TextEditingController()];
  final _hexFocus = FocusNode();
  late final _rgbFocus = [FocusNode(), FocusNode(), FocusNode()];

  Color get color => _c.toColor();

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  @override
  void dispose() {
    _hex.dispose();
    _hexFocus.dispose();
    for (final c in _rgb) {
      c.dispose();
    }
    for (final f in _rgbFocus) {
      f.dispose();
    }
    super.dispose();
  }

  /// 입력 중인 칸은 건드리지 않고 나머지 숫자를 맞춘다
  void _syncFields() {
    final c = color;
    if (!_hexFocus.hasFocus) _hex.text = colorHex(c);
    final v = [(c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round()];
    for (var i = 0; i < 3; i++) {
      if (!_rgbFocus[i].hasFocus) _rgb[i].text = v[i].toString().padLeft(3, '0');
    }
  }

  void _set(HSVColor c, {bool glide = false}) {
    setState(() {
      // 무채색(채도 0·밝기 0)에서도 색상 값을 잃지 않게
      _c = (c.saturation == 0 || c.value == 0) ? c.withHue(_c.hue) : c;
      _glide = glide;
      _syncFields();
    });
    widget.onChanged?.call(color);
  }

  void _setColor(Color c) {
    final h = HSVColor.fromColor(widget.alpha ? c : c.withValues(alpha: 1));
    _set(h.saturation == 0 || h.value == 0 ? h.withHue(_c.hue) : h, glide: true);
  }

  void _onHex(String v) {
    if (RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(v)) _setColor(Color(int.parse('FF$v', radix: 16)).withValues(alpha: _c.alpha));
  }

  void _onRgb(String _) {
    final v = [for (final c in _rgb) int.tryParse(c.text)];
    if (v.any((x) => x == null || x > 255)) return;
    _setColor(Color.fromARGB((_c.alpha * 255).round(), v[0]!, v[1]!, v[2]!));
  }

  @override
  Widget build(BuildContext context) {
    final c = color;
    final opaque = c.withValues(alpha: 1);
    const dur = Duration(milliseconds: 280);
    final glide = _glide ? dur : Duration.zero;
    return Stack(children: [
      // 바깥을 누르면 지금 색으로 닫는다
      Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => Navigator.pop(context, c))),
      Align(
        alignment: widget.bottom ? Alignment.bottomCenter : Alignment.center,
        child: Padding(
          padding: EdgeInsets.only(bottom: widget.bottom ? MediaQuery.paddingOf(context).bottom + MediaQuery.viewInsetsOf(context).bottom + 16 : 0),
          child: SizedBox(
          width: 312,
          // 팝업: 리퀴드 글래스(라이트, 글자가 잘 읽히게 조금 진하게)
          child: LiquidGlassContainer(
            radius: 28,
            dark: false,
            tintOpacity: .8,
            reactive: false,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // 지금 색 | 빠른 색
              SizedBox(
                height: 40,
                child: Row(children: [
                  _Dot(color: c, size: 40),
                  Container(width: 1, height: 24, margin: const EdgeInsets.symmetric(horizontal: 12), color: Colors.black.withValues(alpha: .1)),
                  for (final s in widget.swatches.take(5))
                    Expanded(
                      child: Center(
                        child: GestureDetector(onTap: () => _setColor(s), child: _Dot(color: s, size: 34, selected: s.toARGB32() == c.toARGB32())),
                      ),
                    ),
                ]),
              ),
              Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 16), color: Colors.black.withValues(alpha: .08)),
              // 채도·밝기 판 + 세로 색상 띠 + 투명도 띠
              SizedBox(
                height: 200,
                child: Row(children: [
                  Expanded(
                    child: LayoutBuilder(builder: (context, box) {
                      void pick(Offset p) => _set(_c.withSaturation((p.dx / box.maxWidth).clamp(0.0, 1.0)).withValue(1 - (p.dy / box.maxHeight).clamp(0.0, 1.0)));
                      return GestureDetector(
                        onPanDown: (d) => pick(d.localPosition),
                        onPanUpdate: (d) => pick(d.localPosition),
                        child: Stack(clipBehavior: Clip.none, children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: DecoratedBox(
                                decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.white, HSVColor.fromAHSV(1, _c.hue, 1, 1).toColor()])),
                                child: const DecoratedBox(
                                  decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black])),
                                ),
                              ),
                            ),
                          ),
                          AnimatedPositioned(
                            duration: glide,
                            curve: Curves.easeOutCubic,
                            left: _c.saturation * box.maxWidth - 14,
                            top: (1 - _c.value) * box.maxHeight - 14,
                            child: _Knob(color: opaque),
                          ),
                        ]),
                      );
                    }),
                  ),
                  const SizedBox(width: 16),
                  _Bar(
                    value: 1 - _c.hue / 360,
                    glide: glide,
                    knob: HSVColor.fromAHSV(1, _c.hue, 1, 1).toColor(),
                    onChanged: (t) => _set(_c.withHue(((1 - t) * 360).clamp(0.0, 359.9))),
                    background: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [for (var h = 360; h >= 0; h -= 60) HSVColor.fromAHSV(1, h == 360 ? 359.9 : h.toDouble(), 1, 1).toColor()],
                        ),
                      ),
                    ),
                  ),
                  if (widget.alpha) ...[
                    const SizedBox(width: 16),
                    _Bar(
                      value: _c.alpha,
                      glide: glide,
                      knob: c,
                      onChanged: (t) => _set(_c.withAlpha(t)),
                      background: Stack(fit: StackFit.expand, children: [
                        const CustomPaint(painter: _Checker()),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [opaque.withValues(alpha: 0), opaque]),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 18),
              // #코드 | R G B
              Row(children: [
                Expanded(
                  flex: 5,
                  child: _Field(children: [
                    const _Label('#'),
                    Expanded(child: _Input(controller: _hex, focus: _hexFocus, maxLength: 6, hex: true, onChanged: _onHex)),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 7,
                  child: _Field(children: [
                    for (final (i, l) in const ['R', 'G', 'B'].indexed) ...[
                      if (i > 0) const SizedBox(width: 4),
                      _Label(l),
                      Expanded(child: _Input(controller: _rgb[i], focus: _rgbFocus[i], maxLength: 3, onChanged: _onRgb)),
                    ],
                  ]),
                ),
              ]),
            ]),
          ),
        ),
        ),
      ),
    ]);
  }
}

/// 세로 띠(색상·투명도): 둥근 막대 위 손잡이, 위가 0, 아래가 1
class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.knob, required this.onChanged, required this.background, required this.glide});
  final double value;
  final Color knob;
  final ValueChanged<double> onChanged;
  final Widget background;
  final Duration glide;
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      child: LayoutBuilder(builder: (context, box) {
        void pick(Offset p) => onChanged((p.dy / box.maxHeight).clamp(0.0, 1.0));
        return GestureDetector(
          onPanDown: (d) => pick(d.localPosition),
          onPanUpdate: (d) => pick(d.localPosition),
          child: Stack(clipBehavior: Clip.none, alignment: Alignment.topCenter, children: [
            Positioned.fill(
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.black.withValues(alpha: .06), width: .5),
                ),
                child: background,
              ),
            ),
            AnimatedPositioned(
              duration: glide,
              curve: Curves.easeOutCubic,
              top: (value * (box.maxHeight - 30)).clamp(0.0, box.maxHeight - 30),
              left: 1,
              child: _Knob(color: knob),
            ),
          ]),
        );
      }),
    );
  }
}

/// 흰 고리 손잡이(안에 지금 색)
class _Knob extends StatelessWidget {
  const _Knob({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3.5),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 6, offset: const Offset(0, 1))],
        ),
      );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.size, this.selected = false});
  final Color color;
  final double size;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    // 고른 표시는 앱의 다른 색 칸과 같은 진한 고리
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: size,
      height: size,
      padding: EdgeInsets.all(selected ? 2.5 : 0),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? TripLook.ink : Colors.transparent, width: 2)),
      child: ClipOval(
        child: Stack(fit: StackFit.expand, children: [
          if (color.a < 1) const CustomPaint(painter: _Checker()),
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black.withValues(alpha: .12), width: .5),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.black.withValues(alpha: .12)),
        ),
        child: Row(children: children),
      );
}

const _fieldStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: TripLook.ink, letterSpacing: .4, fontFeatures: [FontFeature.tabularFigures()]);

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(text, style: _fieldStyle.copyWith(color: TripLook.ink3, fontWeight: FontWeight.w500));
}

class _Input extends StatelessWidget {
  const _Input({required this.controller, required this.focus, required this.maxLength, required this.onChanged, this.hex = false});
  final TextEditingController controller;
  final FocusNode focus;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final bool hex;
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        focusNode: focus,
        style: _fieldStyle,
        cursorColor: TripLook.ink,
        cursorWidth: 1.5,
        keyboardType: hex ? TextInputType.visiblePassword : TextInputType.number,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        inputFormatters: [
          FilteringTextInputFormatter.allow(hex ? RegExp('[0-9a-fA-F]') : RegExp('[0-9]')),
          LengthLimitingTextInputFormatter(maxLength),
        ],
        decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 12)),
        onChanged: onChanged,
      );
}

/// 투명도 띠 뒤 체크 무늬
class _Checker extends CustomPainter {
  const _Checker();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final p = Paint()..color = const Color(0xFFE3E3E8);
    const s = 6.0;
    for (var y = 0.0; y < size.height; y += s) {
      for (var x = ((y / s).round().isOdd ? s : 0.0); x < size.width; x += s * 2) {
        canvas.drawRect(Rect.fromLTWH(x, y, s, s), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Checker old) => false;
}
