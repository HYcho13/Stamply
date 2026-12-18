import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/l10n/lang.dart';
import 'package:stamply/state/app_settings.dart';
import 'package:stamply/widgets/passport_cover_art.dart';

/// 여권 커버를 이순신돋움체로 그려 PNG로 남긴다(눈으로 확인용, STAMPLY_RENDER_DIR이 있을 때만 저장).
void main() {
  setUpAll(() async {
    final font = FontLoader(PassportTitle.fontFamily)..addFont(rootBundle.load('assets/fonts/YiSunShinDotum-Bold.ttf'));
    await font.load();
  });

  tearDown(() => L10n.lang = AppLang.ko);

  test('이름이 길면 커버 한 줄에 들어가는 만큼만 받는다', () {
    expect(PassportTitle.fits('지민'), isTrue);
    expect(PassportTitle.fits('김지민'), isTrue);
    expect(PassportTitle.fits('가나다라마바사아자차카타'), isFalse);
    expect(PassportTitle.fits('Christopherson Montgomery'), isFalse);
    expect(PassportTitle.fits('Christopher', AppLang.ko), isTrue);
    expect(PassportTitle.fits('Christopher Robin', AppLang.en), isFalse);
    const f = PassportNameFormatter();
    const old = TextEditingValue(text: '김지민');
    expect(f.formatEditUpdate(old, const TextEditingValue(text: '김지민가나다라마바사아자차')).text, '김지민', reason: '넘치면 앞 값 그대로');
    expect(f.formatEditUpdate(old, const TextEditingValue(text: '김혜')).text, '김혜', reason: '지우기는 늘 된다');
  });

  for (final (lang, name) in [(AppLang.ko, '김지민'), (AppLang.en, 'Jimin')]) {
    testWidgets('커버 그림 ${lang.code}', (tester) async {
      L10n.lang = lang;
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(const Size(400, 540));
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(width: 400, height: 540, child: PassportCoverArt(cover: coverOf('navy'), name: name)),
          ),
        ),
      ));
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await tester.pumpAndSettle();
      final dir = Platform.environment['STAMPLY_RENDER_DIR'];
      if (dir == null) return;
      await tester.runAsync(() async {
        final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ImageByteFormat.png);
        File('$dir/cover_${lang.code}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
