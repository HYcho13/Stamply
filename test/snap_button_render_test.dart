import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/screens/world/passport.dart';
import 'package:stamply/state/app_settings.dart';
import 'package:stamply/widgets/snap_button.dart';

/// 스냅 단추를 그려 PNG로 남긴다(눈으로 확인용, STAMPLY_RENDER_DIR이 있을 때만 저장).
void main() {
  Future<void> shoot(WidgetTester tester, GlobalKey key, String name) async {
    final dir = Platform.environment['STAMPLY_RENDER_DIR'];
    if (dir == null) return;
    await tester.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
      final png = await img.toByteData(format: ImageByteFormat.png);
      File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }

  testWidgets('금속별 스터드', (tester) async {
    final key = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(480, 180));
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: key,
        child: Container(
          color: const Color(0xFFB9D8C8),
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            for (final m in [SnapMetal.brass, SnapMetal.gunmetal, SnapMetal.roseGold])
              Expanded(child: Padding(padding: const EdgeInsets.all(16), child: SnapStud(metal: m))),
          ]),
        ),
      ),
    ));
    expect(find.byType(CustomPaint), findsWidgets);
    await shoot(tester, key, 'snap_metals');
  });

  for (final id in ['tooled', 'pinkq']) {
    for (final unsnap in [0.0, .55]) {
      testWidgets('커버 $id 스냅 $unsnap', (tester) async {
        final key = GlobalKey();
        await tester.binding.setSurfaceSize(const Size(400, 540));
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(width: 400, height: 540, child: PassportCoverView(cover: coverOf(id), unsnap: unsnap, shadow: false)),
            ),
          ),
        ));
        await tester.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
        });
        await tester.pumpAndSettle();
        expect(find.byType(SnapStud), findsOneWidget);
        await shoot(tester, key, 'cover_${id}_$unsnap');
      });
    }
  }
}
