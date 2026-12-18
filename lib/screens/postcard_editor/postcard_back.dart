import 'package:flutter/material.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../widgets/look.dart';
import '../../widgets/postcard_front.dart' show postcardPaper;

/// '2026-11-05' + '16:00' → '2026. 11. 5. 16:00'
String postcardDate(String day, String time) {
  final p = day.split('-');
  final d = p.length == 3 ? '${p[0]}. ${int.parse(p[1])}. ${int.parse(p[2])}.' : day;
  return time.isEmpty ? d : '$d $time';
}

/// 엽서 뒷면: 왼쪽은 줄 친 메모, 오른쪽은 우표 자리·날짜·장소
class PostcardBack extends StatelessWidget {
  const PostcardBack({super.key, required this.item, required this.memo, this.readOnly = false});
  final TripItem item;
  final TextEditingController memo;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth, h = c.maxHeight, pad = w * .05;
      final line = h * .12; // 줄 간격
      final fs = line * .5;
      return ColoredBox(
        color: postcardPaper,
        child: Padding(
          padding: EdgeInsets.all(pad),
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              flex: 11,
              child: CustomPaint(
                painter: _RulePainter(line),
                child: TextField(
                  controller: memo,
                  readOnly: readOnly,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: TextStyle(fontSize: fs, height: line / fs, color: TripLook.ink),
                  decoration: InputDecoration.collapsed(
                    hintText: tr('이 날의 이야기를 적어 보세요', 'Write about this day'),
                    hintStyle: TextStyle(fontSize: fs, height: line / fs, color: TripLook.ink3),
                  ),
                ),
              ),
            ),
            Container(width: 1, margin: EdgeInsets.symmetric(horizontal: pad * .8), color: const Color(0xFFD8D6D0)),
            Expanded(
              flex: 8,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                // 우표 자리
                Container(
                  width: w * .14,
                  height: w * .17,
                  decoration: BoxDecoration(border: Border.all(color: const Color(0xFFC9C6BE), width: 1.2), borderRadius: BorderRadius.circular(3)),
                  alignment: Alignment.center,
                  child: Text('STAMP', style: TextStyle(fontSize: w * .018, letterSpacing: 1, color: const Color(0xFFB4B0A6), fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(postcardDate(item.day, item.time), style: TextStyle(fontSize: fs * .95, fontWeight: FontWeight.w600, color: TripLook.ink)),
                    if (item.place.isNotEmpty) ...[
                      SizedBox(height: h * .02),
                      Row(children: [
                        Icon(Icons.place_outlined, size: fs, color: TripLook.ink2),
                        const SizedBox(width: 3),
                        Flexible(child: Text(item.place, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: fs * .9, color: TripLook.ink2))),
                      ]),
                    ],
                    SizedBox(height: h * .02),
                    Text(item.text, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: fs * .85, color: TripLook.ink3)),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      );
    });
  }
}

class _RulePainter extends CustomPainter {
  _RulePainter(this.gap);
  final double gap;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE3E0D8)
      ..strokeWidth = 1;
    for (var y = gap; y <= size.height; y += gap) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_RulePainter o) => o.gap != gap;
}
