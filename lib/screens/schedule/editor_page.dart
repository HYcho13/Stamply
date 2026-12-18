import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../state/app_settings.dart';
import '../../state/trip_store.dart';
import '../../widgets/confirm_popup.dart';
import '../../widgets/glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/look.dart';
import '../../widgets/pickers.dart';
import '../../widgets/place_field.dart';
import '../../widgets/place_picker.dart';
import '../../widgets/postcard_front.dart';
import '../postcard_editor/postcard_sheet.dart';
import '../../widgets/time_pill.dart';
import '../../widgets/motion.dart';

/// 일정 카드가 그대로 커지며 편집 창이 되는 화면 전환(공유 요소 전환).
/// 휠의 카드와 이 화면의 패널이 같은 Hero 태그를 쓰고, 날아가는 동안 작은 카드 글씨는
/// 사라지고 패널 내용이 커지는 카드 안에서 드러난다.
///
/// [regionTop]은 편집 영역이 시작되는 화면 좌표(휠의 윗변), [cardTop]은 휠에서 카드의 윗변이다.
/// 패널은 카드가 있던 자리 바로 위에 붙어 열리고, 화면 아래를 넘으면 위로 밀린다(시안과 같음).
PageRoute<void> editorRoute({
  required TripStore store,
  required TripItem item,
  required TabTheme theme,
  required double regionTop,
  required double cardTop,
  required ValueChanged<String?> onDone,
}) {
  return PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: Motion.duration(editorDuration),
    reverseTransitionDuration: Motion.duration(editorDuration),
    // 여행 화면 안에서만 TripScope가 있으므로 새 화면에도 같은 여행을 넘겨 준다
    pageBuilder: (context, a, s) => Motion.page(TripScope(
      store: store,
      child: TripLook(
        theme: theme,
        appDark: appDarkOf(context),
        child: EditorPage(item: item, regionTop: regionTop, cardTop: cardTop, onDone: onDone),
      ),
    )),
    transitionsBuilder: (context, a, s, child) => Motion.transition(a, child, () => child),
  );
}

/// 시안의 편집 창 전환 시간과 곡선
const editorDuration = Duration(milliseconds: 500);
const editorCurve = Cubic(.32, .72, 0, 1);

class EditorPage extends StatefulWidget {
  const EditorPage({super.key, required this.item, required this.regionTop, required this.cardTop, required this.onDone});
  final TripItem item;
  final double regionTop, cardTop;
  final ValueChanged<String?> onDone; // 저장 후 휠이 다시 가운데 둘 일정 id (삭제면 null)

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final _text = TextEditingController(text: widget.item.text);
  late final _memo = TextEditingController(text: widget.item.memo);
  late final _place = TextEditingController(text: widget.item.place);
  late Place? _placeInfo = widget.item.placeInfo;
  late String _time = widget.item.time;
  late bool _done = widget.item.done;
  bool _closing = false;

  @override
  void dispose() {
    _text.dispose();
    _memo.dispose();
    _place.dispose();
    super.dispose();
  }

  void _close() {
    if (_closing) return;
    _closing = true;
    final store = TripScope.read(context);
    final it = widget.item;
    if (_text.text.trim().isEmpty) {
      store.remove(it);
      widget.onDone(null);
    } else {
      it
        ..text = _text.text.trim()
        ..memo = _memo.text.trim()
        ..place = _place.text.trim()
        // 고른 뒤 이름을 고쳤으면 PlaceField가 이미 null로 바꿔 둔다
        ..placeInfo = _placeInfo
        ..time = _time
        ..done = _done;
      store.update(it);
      widget.onDone(it.id);
    }
    // 휠이 정렬된 새 자리로 다시 그려진 다음 프레임에 닫아야 카드가 제자리로 돌아간다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _delete() async {
    final card = widget.item.card;
    final ok = await showGlassConfirm(
      context,
      title: tr('이 일정을 삭제할까요?', 'Delete this plan?'),
      message: card != null && !card.isEmpty ? tr('이 일정의 엽서도 함께 지워져요', 'Its postcard will be deleted too') : null,
      confirm: tr('삭제', 'Delete'),
    );
    if (!ok || !mounted || _closing) return;
    _closing = true;
    TripScope.read(context).remove(widget.item);
    widget.onDone(null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  /// 지도 버튼: 지도에서 고른 장소를 바로 이 일정의 장소로 넣는다
  Future<void> _pickOnMap() async {
    final p = await pickPlaceFromMap(context, name: _place.text.trim(), place: _placeInfo, near: TripScope.read(context).nearPlace(widget.item.day, exceptId: widget.item.id));
    if (p == null || !mounted) return;
    _place.text = p.name; // 글자를 먼저 바꿔야 PlaceField가 새 장소를 지우지 않는다
    setState(() => _placeInfo = p);
  }

  Future<void> _pickTime() async {
    final v = await showTimeWheel(context, _time);
    if (v != null) setState(() => _time = v);
  }

  /// 날아가는 동안의 모습: 커지는 유리 카드 안에서 작은 글씨는 사라지고 패널 내용이 드러난다
  Widget _shuttle(BuildContext flightContext, Animation<double> animation, HeroFlightDirection dir, BuildContext fromCtx, BuildContext toCtx) {
    final push = dir == HeroFlightDirection.push;
    final panelCtx = push ? toCtx : fromCtx, cardCtx = push ? fromCtx : toCtx;
    final panel = (panelCtx.widget as Hero).child, card = (cardCtx.widget as Hero).child;
    final panelSize = (panelCtx.findRenderObject() as RenderBox).size;
    final cardSize = (cardCtx.findRenderObject() as RenderBox).size;
    final dark = TripLook.of(context).dark;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(animation.value);
        final radius = lerpDouble(16, 26, t)!;
        final panelIn = const Interval(.3, 1).transform(animation.value);
        final cardOut = 1 - const Interval(0, .35).transform(animation.value);
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(fit: StackFit.expand, children: [
            Opacity(opacity: 1 - panelIn, child: Glass(radius: radius, opacity: dark ? .16 + .46 * t : .62, shadow: false, child: const SizedBox.expand())),
            Positioned(left: 0, top: 0, width: panelSize.width, height: panelSize.height, child: Opacity(opacity: panelIn, child: panel)),
            Positioned(left: 0, top: 0, width: cardSize.width, height: cardSize.height, child: Opacity(opacity: cardOut, child: card)),
          ]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return PopScope(
      canPop: _closing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // 배경은 흐리지 않는다. 휠의 다른 일정이 비켜나고 머리글은 그대로 보인다(시안과 같음).
        body: Stack(children: [
          Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close)),
          Positioned(
            top: widget.regionTop,
            left: 0,
            right: 0,
            bottom: 0,
            child: LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                      child: _AnchorBox(
                        // 카드 윗변보다 74 위에서 열고, 아래 여백 28을 넘으면 위로 민다
                        desired: widget.cardTop - 74 - widget.regionTop - 4,
                        bottomLimit: c.maxHeight - 4 - 28,
                        // 카드 Hero와 시간 알약 Hero는 형제로 둔다(Hero는 서로 품을 수 없다)
                        child: Stack(children: [
                          Hero(
                            tag: 'card-${widget.item.id}',
                            flightShuttleBuilder: _shuttle,
                            child: Material(type: MaterialType.transparency, child: _panel(look)),
                          ),
                          Positioned(
                            left: 16,
                            top: 16,
                            child: GestureDetector(
                                onTap: _pickTime,
                                child:
                                    Hero(tag: 'pill-${widget.item.id}', flightShuttleBuilder: TripLook.heroShuttle, child: TimePill(time: _time, big: true))),
                          ),
                        ]),
                      ),
                    )),
          ),
        ]),
      ),
    );
  }

  Widget _panel(TripLook look) {
    final doneColor = _done ? look.accent.withValues(alpha: .84) : Colors.white.withValues(alpha: .7);
    return Glass(
      radius: 26,
      opacity: .62,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const SizedBox(width: 84, height: 48), // 시간 알약 자리 (알약은 위에 겹쳐 그린다)
          const Spacer(),
          _round(LineIcons.done, doneColor, _done ? look.onAccent : TripLook.ink, () => setState(() => _done = !_done), tr('일정 완료', 'Mark done')),
          const SizedBox(width: 8),
          _round(LineIcons.close16, Colors.white.withValues(alpha: .7), TripLook.ink, _close, tr('닫기', 'Close')),
        ]),
        const SizedBox(height: 14),
        TextField(
          controller: _text,
          maxLines: null,
          style: TextStyle(
            fontSize: 21,
            height: 1.45,
            color: _done ? TripLook.ink3 : TripLook.ink,
            decoration: _done ? TextDecoration.lineThrough : null,
          ),
          decoration: InputDecoration.collapsed(hintText: tr('무엇을 할까요?', 'What’s the plan?')),
        ),
        const SizedBox(height: 18),
        _box(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('메모', 'Note'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: TripLook.ink2)),
          const SizedBox(height: 4),
          TextField(
            controller: _memo,
            maxLines: null,
            minLines: 2,
            style: const TextStyle(fontSize: 15, height: 1.5, color: TripLook.ink),
            decoration: InputDecoration.collapsed(hintText: tr('이 일정에 남길 메모', 'A note for this plan')),
          ),
        ])),
        const SizedBox(height: 12),
        _box(
            Row(children: [
              SizedBox(width: 50, child: Text(tr('장소', 'Place'), style: const TextStyle(fontSize: 15, color: TripLook.ink2))),
              Expanded(
                child: PlaceField(
                  controller: _place,
                  place: _placeInfo,
                  onPlace: (p) => setState(() => _placeInfo = p),
                  near: TripScope.read(context).nearPlace(widget.item.day, exceptId: widget.item.id),
                  style: const TextStyle(fontSize: 16, color: TripLook.ink),
                ),
              ),
              const SizedBox(width: 10),
              _MapButton(onTap: _pickOnMap),
            ]),
            vertical: 0,
            height: 50),
        Padding(padding: const EdgeInsets.fromLTRB(4, 22, 4, 10), child: Text(tr('엽서', 'Postcard'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: TripLook.ink))),
        _postcard(look),
        const SizedBox(height: 18),
        // 일정 삭제: 맨 아래 빨간 글자 줄, 누르면 한 번 더 묻는다
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: _delete,
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withValues(alpha: .06), width: .5),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const LineIcon(LineIcons.trash, size: 17, color: Color(0xFFFF3B30)),
                const SizedBox(width: 6),
                Text(tr('일정 삭제', 'Delete plan'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFFFF3B30))),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  final _postcardKey = GlobalKey();

  /// 엽서가 있으면 앞면 미리보기, 없으면 "엽서 쓰기". 누르면 엽서 편집기가 이 자리에서 커지며 열린다.
  Widget _postcard(TripLook look) {
    final card = widget.item.card;
    final has = card != null && !card.isEmpty;
    return Semantics(
      button: true,
      label: has ? tr('엽서 고치기', 'Edit postcard') : tr('엽서 쓰기', 'Write a postcard'),
      child: GestureDetector(
        onTap: () async {
          await openPostcardSheet(context, widget.item);
          if (mounted) setState(() {});
        },
        child: has
            ? _PostcardPreview(card: card, seed: widget.item.id, frontKey: _postcardKey)
            : AspectRatio(key: _postcardKey, aspectRatio: postcardAspect, child: const _BlankPostcard()),
      ),
    );
  }

  Widget _box(Widget child, {double vertical = 12, double? height}) => Container(
        height: height,
        padding: EdgeInsets.fromLTRB(14, vertical, 14, vertical == 12 ? 10 : vertical),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withValues(alpha: .06), width: .5),
        ),
        child: child,
      );

  Widget _round(LineIconData icon, Color bg, Color fg, VoidCallback onTap, String label) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 42,
            height: 42,
            decoration: BoxDecoration(shape: BoxShape.circle, color: bg, border: Border.all(color: Colors.black.withValues(alpha: .06), width: .5)),
            child: Center(child: LineIcon(icon, color: fg)),
          ),
        ),
      );
}

/// 자식을 [desired] 높이에 두되, 아래가 [bottomLimit]를 넘으면 위로(0까지) 민다.
/// 자식 높이를 알아야 자리를 정할 수 있어 레이아웃 단계에서 계산한다.
class _AnchorBox extends SingleChildRenderObjectWidget {
  const _AnchorBox({required this.desired, required this.bottomLimit, required super.child});
  final double desired, bottomLimit;

  @override
  _RenderAnchorBox createRenderObject(BuildContext context) => _RenderAnchorBox(desired, bottomLimit);

  @override
  void updateRenderObject(BuildContext context, _RenderAnchorBox r) => r
    ..desired = desired
    ..bottomLimit = bottomLimit;
}

class _RenderAnchorBox extends RenderShiftedBox {
  _RenderAnchorBox(this._desired, this._bottomLimit) : super(null);
  double _desired, _bottomLimit;
  set desired(double v) {
    if (v == _desired) return;
    _desired = v;
    markNeedsLayout();
  }

  set bottomLimit(double v) {
    if (v == _bottomLimit) return;
    _bottomLimit = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child!;
    c.layout(BoxConstraints(minWidth: constraints.minWidth, maxWidth: constraints.maxWidth), parentUsesSize: true);
    final top = math.max(0.0, math.min(_desired, _bottomLimit - c.size.height));
    (c.parentData! as BoxParentData).offset = Offset(0, top);
    size = constraints.constrain(Size(constraints.maxWidth, top + c.size.height));
  }
}

/// 쓴 엽서 미리보기: 왼쪽에 사진(여러 장이면 겹쳐서), 오른쪽에 날짜 없는 손글씨 메모
/// 쓴 엽서: 엽서 탭과 같은 앞면(콜라주)을 종이 카드 그대로 보여주고,
/// 아래에 뒷면 메모 한 줄과 "고치기" 유리 알약을 둔다.
class _PostcardPreview extends StatelessWidget {
  const _PostcardPreview({required this.card, required this.seed, required this.frontKey});
  final Postcard card;
  final String seed;
  final Key frontKey;
  @override
  Widget build(BuildContext context) {
    // 레이어가 아직 없는 엽서(예전 데이터)는 편집기가 처음 열 때와 같은 기본 배치로 보여준다(저장은 하지 않음)
    final layers = card.layers ?? scatterMedia([for (final m in card.media) m.path], seed: seed);
    final photos = card.media.where((m) => !m.isVideo).length, videos = card.media.length - photos;
    final count = [
      if (photos > 0) tr('사진 $photos', '$photos photo${photos == 1 ? '' : 's'}'),
      if (videos > 0) tr('영상 $videos', '$videos video${videos == 1 ? '' : 's'}'),
    ].join(' · ');
    final memo = card.memo.trim();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AspectRatio(
        key: frontKey,
        aspectRatio: postcardAspect,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 2, offset: const Offset(0, 1)),
              BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 24, offset: const Offset(0, 10), spreadRadius: -6),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: IgnorePointer(child: PostcardFront(card: card, layers: layers)),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (memo.isNotEmpty)
                Text(memo, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, height: 1.4, color: TripLook.ink)),
              if (count.isNotEmpty || memo.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: memo.isEmpty ? 0 : 2),
                  child: Text(count.isEmpty ? tr('뒷면 메모를 남겨 보세요', 'Add a note on the back') : count, style: const TextStyle(fontSize: 12.5, color: TripLook.ink3)),
                ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        // 편집 창은 늘 밝은 유리판이라 알약도 밝은 유리
        Glass(
          radius: 17,
          opacity: .8,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const LineIcon(LineIcons.pencil, size: 13, color: TripLook.ink),
            const SizedBox(width: 5),
            Text(tr('고치기', 'Edit'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: TripLook.ink)),
          ]),
        ),
      ]),
    ]);
  }
}

/// 지도 버튼(시안의 .map-btn: 높이 30, 둥글기 15, 옅은 회색 바탕, 핀 + "지도")
class _MapButton extends StatelessWidget {
  const _MapButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: tr('지도', 'Map'),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: 30,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(15)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              LineIcon(LineIcons.pin, size: 11, color: TripLook.ink),
              SizedBox(width: 4),
              Text(tr('지도', 'Map'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: TripLook.ink)),
            ]),
          ),
        ),
      );
}

/// 아직 쓰지 않은 엽서: 점선 테두리, 오른쪽 위 우표 자리, 오른쪽 아래 주소 줄, 가운데 "엽서 쓰기"
class _BlankPostcard extends StatelessWidget {
  const _BlankPostcard();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashBorder(radius: 18),
      child: Container(
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .5), borderRadius: BorderRadius.circular(18)),
        child: LayoutBuilder(builder: (context, box) {
          return Stack(children: [
            Positioned(top: 16, right: 16, width: 40, height: 50, child: CustomPaint(painter: _DashBorder(radius: 6))),
            Positioned(
              right: 16,
              bottom: 18,
              width: box.maxWidth * .36,
              child: Column(children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(height: 9),
                  Container(height: 1, color: const Color(0xFFD2D2D7)),
                ],
              ]),
            ),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .05), shape: BoxShape.circle),
                  child: const Center(child: LineIcon(LineIcons.plus18, size: 18, strokeWidth: 2, color: TripLook.ink)),
                ),
                Text(tr('엽서 쓰기', 'Write a postcard'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: TripLook.ink)),
                const SizedBox(height: 6),
                Text(tr('사진, 손글씨, 그림으로 이 일정을 남겨요', 'Keep this plan with photos, handwriting and drawings'), style: const TextStyle(fontSize: 13, color: TripLook.ink2)),
              ]),
            ),
          ]);
        }),
      ),
    );
  }
}

class _DashBorder extends CustomPainter {
  _DashBorder({required this.radius});
  final double radius;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFC2C2C8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.75), Radius.circular(radius)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashBorder old) => old.radius != radius;
}