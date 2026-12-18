import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/media_import.dart';
import '../../state/trip_store.dart';
import '../../widgets/glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import '../schedule/editor_page.dart' show editorCurve;
import '../../widgets/motion.dart';

/// 엽서 쓰기: 이 일정에 사진·영상을 등록하고 감상 메모를 남긴다.
/// 글씨·그림·스티커 꾸미기는 콜라주 탭에서 한다.
Future<void> openPostcardSheet(BuildContext context, TripItem item) {
  final store = TripScope.read(context);
  final look = TripLook.of(context);
  return Navigator.of(context).push(PageRouteBuilder<void>(
    opaque: false,
    transitionDuration: Motion.duration(const Duration(milliseconds: 520)),
    reverseTransitionDuration: Motion.duration(const Duration(milliseconds: 380)),
    pageBuilder: (_, __, ___) => Motion.page(TripScope(store: store, child: look.wrap(_PostcardSheet(item: item)))),
    transitionsBuilder: (_, a, __, child) => Motion.transition(a, child, () {
      final t = CurvedAnimation(parent: a, curve: editorCurve);
      return FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: const Interval(0, .5)),
        child: AnimatedBuilder(
          animation: t,
          builder: (_, c) => Transform.translate(offset: Offset(0, 40 * (1 - t.value)), child: Transform.scale(scale: .96 + .04 * t.value, child: c)),
          child: child,
        ),
      );
    }),
  ));
}

class _PostcardSheet extends StatefulWidget {
  const _PostcardSheet({required this.item});
  final TripItem item;
  @override
  State<_PostcardSheet> createState() => _PostcardSheetState();
}

class _PostcardSheetState extends State<_PostcardSheet> {
  late final List<MediaItem> _media = [...?widget.item.card?.media];
  late final _memo = TextEditingController(text: widget.item.card?.memo ?? '');
  int _busy = 0;
  final _added = <MediaItem>[];

  @override
  void dispose() {
    _memo.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final imp = MediaImport();
    final picked = await imp.pick();
    for (final x in picked) {
      setState(() => _busy++);
      try {
        final m = await imp.importOne(x);
        _added.add(m);
        if (mounted) setState(() => _media.add(m));
      } catch (_) {
        if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(tr('가져오지 못한 파일이 있어요', 'Some files couldn’t be added'))));
      } finally {
        if (mounted) setState(() => _busy--);
      }
    }
  }

  void _save() {
    final store = TripScope.read(context);
    final it = widget.item;
    final memo = _memo.text.trim();
    final old = it.card?.media ?? const <MediaItem>[];
    final removed = old.where((m) => !_media.any((x) => x.path == m.path)).toList();
    if (_media.isEmpty && memo.isEmpty) {
      it.card = null;
    } else {
      // 사진 목록이 곧 엽서다(예전 편집기의 레이어는 더 쓰지 않는다)
      it.card = Postcard(media: List.of(_media), memo: memo);
    }
    store.update(it);
    for (final m in removed) {
      if (!m.isAsset) store.deleteFile(m.path);
    }
    _added.clear();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(it.card == null ? tr('엽서를 비웠어요', 'Postcard cleared') : tr('엽서를 저장했어요', 'Postcard saved')), duration: const Duration(seconds: 2)));
    Navigator.pop(context);
  }

  Widget _h(String t, Color c) => Padding(padding: const EdgeInsets.fromLTRB(2, 14, 2, 8), child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c)));

  void _close() {
    // 저장하지 않고 닫으면 새로 가져온 파일은 지운다
    final store = TripScope.read(context);
    for (final m in _added) {
      store.deleteFile(m.path);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final pad = MediaQuery.paddingOf(context);
    final ink = look.appDark ? const Color(0xFFF5F5F7) : TripLook.ink, ink2 = look.appDark ? const Color(0xFFA1A1A8) : TripLook.ink2;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          Positioned.fill(child: ColoredBox(color: look.appDark ? const Color(0xFF111114) : const Color(0xFFF2F2F5))),
          ListView(
            padding: EdgeInsets.fromLTRB(16, pad.top + 66 + 8, 16, pad.bottom + 28),
            children: [
              _h(tr('사진·영상 ${_media.length}개', 'Photos & videos ${_media.length}'), ink2),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final (i, m) in _media.indexed)
                    Stack(fit: StackFit.expand, children: [
                      ClipRRect(borderRadius: BorderRadius.circular(14), child: ColoredBox(color: const Color(0xFFE5E5EA), child: MediaView(m))),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () => setState(() => _media.removeAt(i)),
                          child: Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5), shape: BoxShape.circle),
                            child: const Text('×', style: TextStyle(fontSize: 15, height: 1.1, color: Colors.white)),
                          ),
                        ),
                      ),
                    ]),
                  for (var i = 0; i < _busy; i++)
                    Container(
                      decoration: BoxDecoration(color: look.dark ? Colors.white.withValues(alpha: .08) : Colors.black.withValues(alpha: .05), borderRadius: BorderRadius.circular(12)),
                      child: const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                    ),
                  GestureDetector(
                    onTap: _add,
                    child: CustomPaint(
                      painter: _Dashed(color: look.appDark ? Colors.white.withValues(alpha: .25) : const Color(0xFFD2D2D7)),
                      child: Center(child: Text(tr('+ 사진·영상', '+ Photos & videos'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: ink2))),
                    ),
                  ),
                ],
              ),
              _h(tr('메모', 'Note'), ink2),
              Glass(
                radius: 16,
                tint: look.appDark ? const Color(0xFF2A2A30) : Colors.white,
                opacity: look.appDark ? .5 : .62,
                padding: const EdgeInsets.all(14),
                child: TextField(
                  controller: _memo,
                  minLines: 4,
                  maxLines: 10,
                  style: TextStyle(fontSize: 15, height: 1.45, color: ink),
                  decoration: InputDecoration(border: InputBorder.none, hintText: tr('이 일정의 감상을 남겨요', 'How was it?'), hintStyle: TextStyle(color: ink2)),
                ),
              ),
            ],
          ),
          Positioned(
            top: pad.top + 14,
            left: 16,
            right: 16,
            child: Row(children: [
              GestureDetector(
                onTap: _close,
                child: Glass(radius: 22, tint: look.appDark ? const Color(0xFF2A2A30) : Colors.white, opacity: .4, child: SizedBox(width: 44, height: 44, child: Center(child: LineIcon(LineIcons.close16, color: ink)))),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _busy > 0 ? null : _save,
                child: AnimatedOpacity(
                  opacity: _busy > 0 ? .4 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: look.appDark ? Colors.white : const Color(0xFF1D1D1F), borderRadius: BorderRadius.circular(20)),
                    child: Text(tr('저장', 'Save'), style: TextStyle(color: look.appDark ? const Color(0xFF1D1D1F) : Colors.white, fontWeight: FontWeight.w600, fontSize: 14)),
                  ),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Dashed extends CustomPainter {
  _Dashed({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(.5), const Radius.circular(14)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 6) {
        canvas.drawPath(m.extractPath(d, d + 3), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}
