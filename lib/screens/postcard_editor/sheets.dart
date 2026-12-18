import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../widgets/glass.dart';
import '../../widgets/look.dart';
import '../../widgets/stickers.dart';

/// 펜·글자 색
const penColors = <Color>[
  Color(0xFF1D1D1F), Color(0xFFFFFFFF), Color(0xFFFF3B30), Color(0xFFFF9500),
  Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF007AFF), Color(0xFFAF52DE),
];

/// 펜 굵기(캔버스 가로 대비)
const penWidths = <double>[.005, .01, .02];

/// 유리 시트 공통 틀
Future<T?> _glassSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  final look = TripLook.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .12),
    builder: (ctx) => TripLook(
      theme: look.theme,
      appDark: look.appDark,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(top: false, child: Glass(radius: 28, opacity: .82, padding: const EdgeInsets.all(18), child: builder(ctx))),
      ),
    ),
  );
}

typedef TextResult = ({String text, Color color});

/// 글자 넣기·고치기. 빈 글자로 완료하면 그 글자를 빼는 것으로 본다.
Future<TextResult?> showTextSheet(BuildContext context, {String text = '', Color color = const Color(0xFF1D1D1F)}) {
  final ctrl = TextEditingController(text: text);
  var picked = color;
  return _glassSheet<TextResult>(
    context,
    (ctx) => StatefulBuilder(
      builder: (ctx, set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(text.isEmpty ? tr('글자 넣기', 'Add text') : tr('글자 고치기', 'Edit text'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: picked == Colors.white ? TripLook.ink2 : Colors.white.withValues(alpha: .7), borderRadius: BorderRadius.circular(14)),
          child: TextField(
            controller: ctrl,
            autofocus: true,
            minLines: 1,
            maxLines: 4,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: picked),
            decoration: InputDecoration.collapsed(hintText: tr('하고 싶은 말', 'Say something')),
          ),
        ),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final c in penColors)
            GestureDetector(
              onTap: () => set(() => picked = c),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: c == picked ? TripLook.ink : Colors.black.withValues(alpha: .1), width: c == picked ? 2.5 : 1),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: TripLook.ink, minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
          onPressed: () => Navigator.pop(ctx, (text: ctrl.text.trim(), color: picked)),
          child: Text(tr('완료', 'Done')),
        ),
      ]),
    ),
  );
}

/// 테이프·스티커 고르기
Future<String?> showStickerSheet(BuildContext context) => _glassSheet<String>(
      context,
      (ctx) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('테이프·스티커', 'Tape & stickers'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 12, children: [
          for (final s in stickers)
            Semantics(
              button: true,
              label: s.label,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx, s.id),
                child: Container(
                  width: s.aspect > 1.5 ? 120 : 56,
                  height: 56,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: .55), borderRadius: BorderRadius.circular(14)),
                  child: Center(child: AspectRatio(aspectRatio: s.aspect, child: s.builder())),
                ),
              ),
            ),
        ]),
      ]),
    );
