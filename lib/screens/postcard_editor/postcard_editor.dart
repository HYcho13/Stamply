import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/media_files.dart';
import '../../services/media_import.dart';
import '../../state/trip_store.dart';
import '../../widgets/glass.dart';
import '../../widgets/grow_from_rect.dart';
import '../../widgets/look.dart';
import '../../widgets/postcard_front.dart';
import '../schedule/editor_page.dart' show editorCurve, editorDuration;
import 'postcard_back.dart';
import 'sheets.dart';
import '../../widgets/motion.dart';

/// 엽서 편집기. 일정 편집 창의 엽서 미리보기([from], 화면 좌표)가 그대로 커지며 열리고,
/// 닫으면 그 자리로 돌아간다. 미리보기는 이미 편집 창 Hero 안에 있어 Hero 대신 [GrowFromRect]를 쓴다.
PageRoute<void> postcardEditorRoute({required TripStore store, required TripItem item, required TabTheme theme, Rect? from}) => PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: Motion.duration(editorDuration),
      reverseTransitionDuration: Motion.duration(editorDuration),
      pageBuilder: (context, a, s) => Motion.page(TripScope(store: store, child: TripLook(theme: theme, child: PostcardEditorPage(item: item, from: from)))),
      transitionsBuilder: (context, a, s, child) => Motion.transition(a, child, () => child),
    );

enum _Mode { arrange, pen }

/// 앞면: 사진·영상, 손글씨·그림, 글자, 테이프·스티커를 자유롭게 놓는 캔버스.
/// 뒷면: 날짜와 엽서 메모. 닫을 때 저장한다.
class PostcardEditorPage extends StatefulWidget {
  const PostcardEditorPage({super.key, required this.item, this.from});
  final TripItem item;
  final Rect? from;

  @override
  State<PostcardEditorPage> createState() => _PostcardEditorPageState();
}

class _PostcardEditorPageState extends State<PostcardEditorPage> with SingleTickerProviderStateMixin {
  late final Postcard _card = widget.item.card ?? Postcard();
  late final List<PostcardLayer> _layers = _card.ensureLayers(widget.item.id);
  late final _memo = TextEditingController(text: _card.memo);
  late final _flip = AnimationController(vsync: this, duration: editorDuration);

  _Mode _mode = _Mode.arrange;
  String? _selectedId;
  Color _penColor = penColors.first;
  double _penWidth = penWidths[1];
  String? _busy; // 가져오는 중 문구
  bool _saved = false;

  PostcardLayer? get _selected => _layers.where((l) => l.id == _selectedId).firstOrNull;

  @override
  void initState() {
    super.initState();
    // 뒤집기가 끝나면 도구 막대(앞면/뒷면 표시)를 다시 그린다
    _flip.addStatusListener((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _memo.dispose();
    _flip.dispose();
    super.dispose();
  }

  // ── 저장 ─────────────────────────────────────────────

  void _save() {
    if (_saved) return;
    _saved = true;
    _card
      ..layers = _layers
      ..memo = _memo.text.trim();
    final removed = _card.pruneMedia();
    widget.item.card = _card.isEmpty ? null : _card;
    TripScope.read(context).update(widget.item);
    // 엽서에서 뺀 사진·영상 파일은 지운다(앱에 든 예시 파일은 그대로)
    for (final m in removed) {
      if (!m.isAsset) MediaFiles.instance.delete(m.path);
    }
  }

  void _close() {
    _save();
    _flipFrontOnClose();
    Navigator.of(context).pop();
  }

  /// 뒷면을 보다가 닫으면 작아지면서 앞면으로 돌아온다(미리보기는 앞면이다)
  void _flipFrontOnClose() {
    FocusScope.of(context).unfocus();
    if (_flip.value > 0) _flip.animateBack(0, curve: editorCurve);
  }

  // ── 캔버스 손가락 ──────────────────────────────────────

  PostcardLayer? _target;
  Offset _startFocal = Offset.zero;
  double _sx = 0, _sy = 0, _ss = 1, _sr = 0;
  StrokeLayer? _stroke;

  void _tap(Offset p, Size canvas) {
    if (_mode == _Mode.pen) return;
    final hit = hitLayer(_layers, p, canvas, _card);
    setState(() => _selectedId = hit?.id);
  }

  void _scaleStart(ScaleStartDetails d, Size canvas) {
    if (_mode == _Mode.pen) {
      if (d.pointerCount > 1) return;
      final s = StrokeLayer(id: newId('s'), color: _penColor, width: _penWidth, points: [_norm(d.localFocalPoint, canvas)]);
      setState(() {
        _stroke = s;
        _layers.add(s);
      });
      return;
    }
    // 두 손가락이면 레이어 위가 아니어도 선택된 레이어를 움직인다
    final hit = hitLayer(_layers, d.localFocalPoint, canvas, _card);
    final t = hit ?? (d.pointerCount > 1 ? _selected : null);
    _target = t;
    if (t == null) return;
    _startFocal = d.localFocalPoint;
    _sx = t.x;
    _sy = t.y;
    _ss = t.scale;
    _sr = t.rotation;
    setState(() => _selectedId = t.id);
  }

  void _scaleUpdate(ScaleUpdateDetails d, Size canvas) {
    if (_mode == _Mode.pen) {
      final s = _stroke;
      if (s == null) return;
      final p = _norm(d.localFocalPoint, canvas);
      if ((p - s.points.last).distance < .002) return;
      setState(() => s.points.add(p));
      return;
    }
    final t = _target;
    if (t == null) return;
    final delta = d.localFocalPoint - _startFocal;
    setState(() {
      t.x = (_sx + delta.dx / canvas.width).clamp(-.1, 1.1);
      t.y = (_sy + delta.dy / canvas.height).clamp(-.1, 1.1);
      if (d.pointerCount > 1) {
        t.scale = (_ss * d.scale).clamp(.15, 8.0);
        t.rotation = _sr + d.rotation;
      }
    });
  }

  void _scaleEnd() {
    _target = null;
    _stroke = null;
  }

  Offset _norm(Offset p, Size canvas) => Offset((p.dx / canvas.width).clamp(0.0, 1.0), (p.dy / canvas.height).clamp(0.0, 1.0));

  // ── 레이어 추가 ────────────────────────────────────────

  final _rand = math.Random();

  /// 새 레이어는 가운데 근처에 살짝 기울여 놓는다
  T _place<T extends PostcardLayer>(T l) {
    l
      ..x = .5 + (_rand.nextDouble() - .5) * .16
      ..y = .5 + (_rand.nextDouble() - .5) * .16
      ..rotation = (_rand.nextDouble() - .5) * .14;
    return l;
  }

  Future<void> _addMedia() async {
    final import = MediaImport();
    final picked = await import.pick();
    if (picked.isEmpty || !mounted) return;
    setState(() => _busy = tr('사진을 가져오고 있어요', 'Bringing in photos'));
    var failed = 0;
    for (final x in picked) {
      try {
        final m = await import.importOne(x, onVideo: () {
          if (mounted) setState(() => _busy = tr('영상을 줄이고 있어요', 'Compressing video'));
        });
        if (!mounted) return;
        setState(() {
          _card.media.add(m);
          // 세로로 긴 사진·영상도 엽서 높이의 80% 안에 들어오게 처음 크기를 정한다
          final fit = .8 * m.aspect / (MediaLayer.baseWidth * postcardAspect);
          final l = _place(MediaLayer(id: newId('l'), path: m.path, scale: math.min(1.0, fit)));
          _layers.add(l);
          _selectedId = l.id;
        });
      } catch (e) {
        failed++;
        debugPrint('가져오기 실패: $e');
      }
    }
    if (!mounted) return;
    setState(() => _busy = null);
    if (failed > 0) _toast(tr('$failed개는 가져오지 못했어요', 'Couldn’t bring in $failed'));
  }

  Future<void> _addText([TextLayer? editing]) async {
    final r = await showTextSheet(context, text: editing?.text ?? '', color: editing?.color ?? penColors.first);
    if (r == null || !mounted) return;
    setState(() {
      if (editing != null) {
        if (r.text.isEmpty) {
          _layers.remove(editing);
        } else {
          editing
            ..text = r.text
            ..color = r.color;
        }
      } else if (r.text.isNotEmpty) {
        final l = _place(TextLayer(id: newId('l'), text: r.text, color: r.color));
        _layers.add(l);
        _selectedId = l.id;
      }
    });
  }

  Future<void> _addSticker() async {
    final id = await showStickerSheet(context);
    if (id == null || !mounted) return;
    setState(() {
      final l = _place(StickerLayer(id: newId('l'), sticker: id));
      _layers.add(l);
      _selectedId = l.id;
    });
  }

  // ── 선택한 레이어 ──────────────────────────────────────

  void _move(int dir) {
    final l = _selected;
    if (l == null) return;
    final i = _layers.indexOf(l), j = (i + dir).clamp(0, _layers.length - 1);
    if (i == j) return;
    setState(() => _layers
      ..removeAt(i)
      ..insert(j, l));
  }

  void _delete() {
    final l = _selected;
    if (l == null) return;
    setState(() {
      _layers.remove(l);
      _selectedId = null;
    });
  }

  void _undoStroke() {
    final i = _layers.lastIndexWhere((l) => l is StrokeLayer);
    if (i >= 0) setState(() => _layers.removeAt(i));
  }

  void _toggleFlip() {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedId = null;
      _mode = _Mode.arrange;
    });
    _flip.value < .5 ? _flip.animateTo(1, curve: editorCurve) : _flip.animateBack(0, curve: editorCurve);
  }

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));

  // ── 화면 ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final route = ModalRoute.of(context)!.animation!;
    // 캔버스 말고는(배경, 위아래 막대) 제자리에서 흐려졌다 나타난다
    final fade = CurvedAnimation(parent: route, curve: const Interval(.25, 1, curve: Curves.easeOut));
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _save();
          _flipFrontOnClose();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: Stack(children: [
          Positioned.fill(child: FadeTransition(opacity: route, child: const ColoredBox(color: Color(0xFFF2F2F5)))),
          SafeArea(
            child: Column(children: [
              FadeTransition(opacity: fade, child: _topBar(look)),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AspectRatio(
                      aspectRatio: postcardAspect,
                      child: GrowFromRect(from: Motion.of(context) ? null : widget.from, animation: route, curve: editorCurve, child: _flipCard(look)),
                    ),
                  ),
                ),
              ),
              FadeTransition(
                opacity: fade,
                child: Column(children: [
                  SizedBox(height: 64, child: _contextBar(look)),
                  _toolbar(look),
                  const SizedBox(height: 12),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _topBar(TripLook look) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(children: [
          const SizedBox(width: 72),
          Expanded(child: Text(tr('엽서', 'Postcard'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
          SizedBox(
            width: 72,
            child: Semantics(
              button: true,
              label: tr('엽서 저장하고 닫기', 'Save postcard and close'),
              child: GestureDetector(
                onTap: _close,
                child: Container(
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: look.accent, borderRadius: BorderRadius.circular(18)),
                  child: Text(tr('완료', 'Done'), style: TextStyle(color: look.onAccent, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ),
        ]),
      );

  /// 앞면과 뒷면을 세로축으로 뒤집는다
  Widget _flipCard(TripLook look) => AnimatedBuilder(
        animation: _flip,
        builder: (context, _) {
          final a = _flip.value * math.pi;
          final back = a > math.pi / 2;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .0012)
              ..rotateY(a),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .14), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: back
                    ? Transform(alignment: Alignment.center, transform: Matrix4.rotationY(math.pi), child: PostcardBack(item: widget.item, memo: _memo))
                    : _canvas(look),
              ),
            ),
          );
        },
      );

  Widget _canvas(TripLook look) => LayoutBuilder(builder: (context, c) {
        final size = c.biggest;
        return Stack(fit: StackFit.expand, children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tap(d.localPosition, size),
            onScaleStart: (d) => _scaleStart(d, size),
            onScaleUpdate: (d) => _scaleUpdate(d, size),
            onScaleEnd: (_) => _scaleEnd(),
            child: PostcardFront(card: _card, layers: _layers, selectedId: _mode == _Mode.arrange ? _selectedId : null, accent: look.accent),
          ),
          if (_layers.isEmpty && _busy == null)
            IgnorePointer(
              child: Center(child: Text(tr('아래에서 사진이나 글자를 더해 보세요', 'Add photos or text below'), style: const TextStyle(color: TripLook.ink3, fontSize: 14))),
            ),
          if (_busy != null)
            ColoredBox(
              color: Colors.white.withValues(alpha: .6),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: TripLook.ink2)),
                  const SizedBox(height: 10),
                  Text(_busy!, style: const TextStyle(color: TripLook.ink2, fontSize: 14)),
                ]),
              ),
            ),
        ]);
      });

  /// 선택한 레이어의 동작, 또는 펜 설정
  Widget _contextBar(TripLook look) {
    if (_mode == _Mode.pen) {
      // 좁은 휴대폰에서는 통째로 줄여 한 줄에 둔다
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (final c in penColors)
            GestureDetector(
              onTap: () => setState(() => _penColor = c),
              child: Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: c == _penColor ? look.accent : Colors.black.withValues(alpha: .08), width: c == _penColor ? 2.5 : 1),
                ),
              ),
            ),
          const SizedBox(width: 6),
          for (final w in penWidths)
            GestureDetector(
              onTap: () => setState(() => _penWidth = w),
              child: Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: w == _penWidth ? Colors.white : Colors.transparent),
                child: Container(width: 4 + w * 500, height: 4 + w * 500, decoration: const BoxDecoration(color: TripLook.ink, shape: BoxShape.circle)),
              ),
            ),
          IconButton(onPressed: _undoStroke, icon: const Icon(Icons.undo_rounded), tooltip: tr('획 되돌리기', 'Undo stroke')),
        ]),
      );
    }
    final l = _selected;
    if (l == null || _flip.value > .5) return const SizedBox();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _chip(Icons.flip_to_back_rounded, tr('뒤로', 'Backward'), () => _move(-1)),
        _chip(Icons.flip_to_front_rounded, tr('앞으로', 'Forward'), () => _move(1)),
        if (l is TextLayer) _chip(Icons.edit_rounded, tr('고치기', 'Edit'), () => _addText(l)),
        _chip(Icons.delete_outline_rounded, tr('빼기', 'Remove'), _delete, danger: true),
      ]),
    );
  }

  Widget _chip(IconData icon, String label, VoidCallback onTap, {bool danger = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: onTap,
          child: Glass(
            radius: 18,
            opacity: .7,
            shadow: false,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 17, color: danger ? const Color(0xFFFF3B30) : TripLook.ink),
              const SizedBox(width: 4),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: danger ? const Color(0xFFFF3B30) : TripLook.ink)),
            ]),
          ),
        ),
      );

  Widget _toolbar(TripLook look) {
    final onBack = _flip.value > .5;
    final pen = _mode == _Mode.pen;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Glass(
        radius: 28,
        opacity: .7,
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _tool(Icons.add_photo_alternate_outlined, tr('사진', 'Photo'), onBack || _busy != null ? null : _addMedia),
          _tool(
              pen ? Icons.check_rounded : Icons.draw_outlined,
              pen ? tr('다 그렸어요', 'Done drawing') : tr('펜', 'Pen'),
              onBack
                  ? null
                  : () => setState(() {
                        _mode = pen ? _Mode.arrange : _Mode.pen;
                        _selectedId = null;
                      }),
              on: pen,
              look: look),
          _tool(Icons.text_fields_rounded, tr('글자', 'Text'), onBack || pen ? null : () => _addText()),
          _tool(Icons.emoji_emotions_outlined, tr('스티커', 'Stickers'), onBack || pen ? null : _addSticker),
          _tool(Icons.flip_rounded, onBack ? tr('앞면', 'Front') : tr('뒷면', 'Back'), _toggleFlip),
        ]),
      ),
    );
  }

  Widget _tool(IconData icon, String label, VoidCallback? onTap, {bool on = false, TripLook? look}) {
    final color = onTap == null ? TripLook.ink3 : (on ? look!.accent : TripLook.ink);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 62,
          height: 52,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}
