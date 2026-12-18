import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/index_letters.dart';
import '../state/app_settings.dart';

/// 글자 색인이 붙은 목록: 오른쪽 끝에 ㄱㄴㄷ(또는 A–Z) 막대가 있고, 목록을 스크롤할 때만 나타난다.
/// 막대를 누르거나 끌면 그 글자로 시작하는 첫 항목으로 바로 간다.
/// [labels]는 이미 정렬된 항목 이름, 모든 항목 높이는 [itemExtent]로 같다.
class IndexedList extends StatefulWidget {
  const IndexedList({super.key, required this.labels, required this.letters, required this.itemExtent, required this.itemBuilder, this.padding = const EdgeInsets.all(4), this.initialIndex = 0});
  final List<String> labels;
  final List<String> letters;
  final double itemExtent;
  final IndexedWidgetBuilder itemBuilder;
  final EdgeInsets padding;

  /// 처음 열릴 때 보이는 줄(고른 항목이 목록 위쪽 근처에 오도록)
  final int initialIndex;

  @override
  State<IndexedList> createState() => _IndexedListState();
}

class _IndexedListState extends State<IndexedList> {
  late final _scroll = ScrollController(initialScrollOffset: (widget.initialIndex - 1).clamp(0, 1 << 20) * widget.itemExtent);
  bool _show = false;
  bool _dragging = false;
  String? _current;
  Timer? _hide;
  late Map<String, int> _first = IndexLetters.firstIndex(widget.labels, widget.letters);

  @override
  void didUpdateWidget(IndexedList old) {
    super.didUpdateWidget(old);
    if (old.labels != widget.labels || old.letters != widget.letters) _first = IndexLetters.firstIndex(widget.labels, widget.letters);
  }

  @override
  void dispose() {
    _hide?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _reveal() {
    _hide?.cancel();
    if (!_show) setState(() => _show = true);
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(milliseconds: 1100), () {
      if (mounted && !_dragging) setState(() => (_show = false, _current = null));
    });
  }

  void _jump(double dy, double height) {
    final n = widget.letters.length;
    final i = (dy / height * n).floor().clamp(0, n - 1);
    final letter = widget.letters[i];
    if (letter == _current) return;
    setState(() => _current = letter);
    HapticFeedback.selectionClick();
    if (!_scroll.hasClients) return;
    final at = (_first[letter] ?? 0) * widget.itemExtent;
    _scroll.jumpTo(at.clamp(0.0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final showBar = widget.labels.length > 12;
    return Stack(children: [
      NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (!showBar || _dragging) return false;
          if (n is ScrollStartNotification || n is ScrollUpdateNotification) _reveal();
          if (n is ScrollEndNotification) _scheduleHide();
          return false;
        },
        child: ListView.builder(
          controller: _scroll,
          padding: widget.padding.copyWith(right: widget.padding.right + (showBar ? 18 : 0)),
          shrinkWrap: true,
          itemExtent: widget.itemExtent,
          itemCount: widget.labels.length,
          itemBuilder: widget.itemBuilder,
        ),
      ),
      if (showBar)
        Positioned(
          top: 6,
          bottom: 6,
          right: 2,
          width: 20,
          child: IgnorePointer(
            ignoring: !_show,
            child: AnimatedOpacity(
              opacity: _show ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: LayoutBuilder(builder: (context, box) {
                void at(Offset p) => _jump(p.dy, box.maxHeight);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) {
                    _reveal();
                    at(d.localPosition);
                  },
                  onTapUp: (_) => _scheduleHide(),
                  onVerticalDragStart: (d) {
                    _dragging = true;
                    _reveal();
                    at(d.localPosition);
                  },
                  onVerticalDragUpdate: (d) => at(d.localPosition),
                  onVerticalDragEnd: (_) {
                    _dragging = false;
                    _scheduleHide();
                  },
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: (c.dark ? Colors.white : Colors.black).withValues(alpha: _dragging ? .08 : .04),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                      for (final l in widget.letters)
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(l,
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.1,
                                  fontWeight: l == _current ? FontWeight.w800 : FontWeight.w600,
                                  color: l == _current ? c.ink : c.ink2,
                                )),
                          ),
                        ),
                    ]),
                  ),
                );
              }),
            ),
          ),
        ),
    ]);
  }
}
