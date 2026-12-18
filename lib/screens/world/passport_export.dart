
part of 'passport.dart';

/// 펼친 여권 이미지(위: 인적 사항, 아래: 올해 도장)를 만들어 갤러리에 저장하고, 알려줄 문구를 돌려준다.
Future<String> exportPassportImage(BuildContext context) async {
  OverlayEntry? entry;
  try {
    final app = AppScope.read(context);
    final home = HomeScope.read(context);
    final year = DateTime.now().year;
    final visited = home.visited;
    final mine = home.seals.entries.where((e) => e.value.startsWith('$year')).toList();
    final photo = app.ppPhotoPath;
    if (photo != null) await precacheImage(FileImage(File(MediaFiles.instance.resolve(photo))), context);
    // 화면 밖에서 한 번에 찍으므로 속지 그림(프로필 쪽, 도장 쪽)도 미리 읽어 둔다
    for (final art in [coverOf(app.ppCover).pageArt(1), coverOf(app.ppCover).pageArt(2)]) {
      if (art != null && context.mounted) await precacheImage(AssetImage(art), context);
    }
    if (!context.mounted) return tr('저장하지 못했어요', 'Couldn’t save');
    final key = GlobalKey();
    final card = PassportExportCard(cover: coverOf(app.ppCover), settings: app, countries: visited.length, stamps: mine, year: year);
    // 화면 밖에 한 번 그려서 찍는다
    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -PassportExportCard.size.width * 3,
        top: 0,
        child: IgnorePointer(child: RepaintBoundary(key: key, child: card)),
      ),
    );
    Overlay.of(context, rootOverlay: true).insert(entry);
    for (var i = 0; i < 3; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    entry.remove();
    entry = null;
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ok = await Gallery.savePng(png!.buffer.asUint8List(), name: 'stamply_${year}_my_trip_$stamp.png');
    return ok ? tr('갤러리에 저장했어요', 'Saved to your gallery') : tr('저장하지 못했어요', 'Couldn’t save');
  } on PlatformException catch (e) {
    return e.code == 'permission' ? tr('사진 저장 권한을 허용해 주세요', 'Please allow saving to Photos') : tr('저장하지 못했어요', 'Couldn’t save');
  } catch (_) {
    return tr('저장하지 못했어요', 'Couldn’t save');
  } finally {
    entry?.remove();
  }
}

/// 여권 내보내기 이미지(세로 9:16): 위에 "202n MY TRIP", 그 아래 펼친 여권.
/// 펼친 여권의 위 장은 인적 사항(TRAVELER PROFILE), 아래 장은 올해 찍은 도장.
class PassportExportCard extends StatelessWidget {
  const PassportExportCard({super.key, required this.cover, required this.settings, required this.countries, required this.stamps, required this.year});
  final PassportCover cover;
  final AppSettings settings;
  final int countries;

  /// 올해 찍은 도장(도장 키 → 날짜), 날짜순
  final List<MapEntry<String, String>> stamps;
  final int year;

  static const size = Size(360, 640);

  @override
  Widget build(BuildContext context) {
    const pageW = 304.0, pageH = pageW * 200 / 270;
    final nations = stamps.map((e) => MarkCatalog.countryOf(e.key)).toSet().length;
    Widget page(Widget content, {required bool top}) {
      final r = top
          ? const BorderRadius.vertical(top: Radius.circular(9), bottom: Radius.circular(3))
          : const BorderRadius.vertical(top: Radius.circular(3), bottom: Radius.circular(9));
      return ClipRRect(
        borderRadius: r,
        child: SizedBox(
          width: pageW,
          height: pageH,
          child: Stack(children: [
            Positioned.fill(child: FittedBox(fit: BoxFit.fill, child: SizedBox(width: 270, height: 200, child: content))),
            // 책등 쪽 그림자
            Positioned(
              left: 0,
              right: 0,
              top: top ? null : 0,
              bottom: top ? 0 : null,
              height: 26,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: top ? Alignment.bottomCenter : Alignment.topCenter,
                    end: top ? Alignment.topCenter : Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: .24), Colors.black.withValues(alpha: .07), Colors.transparent],
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
    }

    return SizedBox(
      width: size.width,
      height: size.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -1.1),
            radius: 1.4,
            colors: [Color.lerp(const Color(0xFFF5F5F7), cover.side, .10)!, const Color(0xFFF5F5F7)],
          ),
        ),
        child: DefaultTextStyle(
          style: const TextStyle(color: Color(0xFF1D1D1F), decoration: TextDecoration.none),
          child: Column(children: [
            const SizedBox(height: 46),
            Text('$year MY TRIP', style: const TextStyle(fontSize: 31, fontWeight: FontWeight.w800, letterSpacing: .8, height: 1.15)),
            const SizedBox(height: 6),
            Text(
              stamps.isEmpty ? tr('올해의 여권', 'This year’s passport') : tr('도장 ${stamps.length}개 · 나라 $nations곳', '${plural(stamps.length, 'stamp')} · ${plural(nations, 'country', 'countries')}'),
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: Color(0xFF8E8E93)),
            ),
            const SizedBox(height: 26),
            // 펼친 여권: 커버(가죽) 위에 두 장. 아래로 종이 두께가 살짝 보인다.
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: cover.side,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 26, offset: const Offset(0, 14), spreadRadius: -6),
                  BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: 1,
                  right: 1,
                  top: 2,
                  bottom: -2.5,
                  child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xFFE9E5D8), borderRadius: BorderRadius.circular(9))),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  page(_ProfilePage(ctx: _PageCtx(cover: cover, index: 1), settings: settings, countries: countries), top: true),
                  page(_YearStampsPage(ctx: _PageCtx(cover: cover, index: 2), stamps: stamps, year: year), top: false),
                ]),
              ]),
            ),
            const Spacer(),
            const Text('STAMPLY', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 3, color: Color(0xFFAEAEB2))),
            const SizedBox(height: 22),
          ]),
        ),
      ),
    );
  }
}

/// 내보내기의 아래 장: 올해 찍은 도장. 4개까지는 여권 VISA 쪽과 같은 자리, 그보다 많으면 격자.
class _YearStampsPage extends StatelessWidget {
  const _YearStampsPage({required this.ctx, required this.stamps, required this.year});
  final _PageCtx ctx;
  final List<MapEntry<String, String>> stamps;
  final int year;

  static const _max = 12;
  static const _tilt = [-.18, .14, .1, -.12, .06, -.08, .16, -.04];

  @override
  Widget build(BuildContext context) {
    final shown = stamps.take(_max).toList();
    final n = shown.length;
    final children = <Widget>[];
    if (n <= 4) {
      for (final (k, e) in shown.indexed) {
        children.add(Positioned(
          left: 270 * _VisaPage._spots[k].$1 + (k % 3) * 6,
          top: 200 * _VisaPage._spots[k].$2 + 4,
          child: Transform.rotate(
            angle: _VisaPage._spots[k].$3 + (k % 2) * .1,
            child: CountryStamp(code: e.key, day: e.value, color: _VisaPage._colors[k % _VisaPage._colors.length], size: _VisaPage.stampH, width: _VisaPage.stampW),
          ),
        ));
      }
    } else {
      final cols = n <= 6 ? 3 : 4;
      final rows = (n / cols).ceil();
      const top = 20.0, h = 200 - top - 14, w = 270 - 16;
      final cw = w / cols, ch = h / rows;
      final sw = math.min(_VisaPage.stampW, cw * 1.04), sh = math.min(_VisaPage.stampH, ch * 1.04);
      for (final (k, e) in shown.indexed) {
        final c = k % cols, r = k ~/ cols;
        children.add(Positioned(
          left: 8 + cw * (c + .5) - sw / 2 + (r.isOdd ? 5 : -3),
          top: top + ch * (r + .5) - sh / 2,
          child: Transform.rotate(
            angle: _tilt[k % _tilt.length],
            child: CountryStamp(code: e.key, day: e.value, color: _VisaPage._colors[k % _VisaPage._colors.length], size: sh, width: sw),
          ),
        ));
      }
    }
    return _Paper(
      ctx: ctx,
      painter: _PaperPainter(ctx, seed: ctx.index, rosette: true, scenery: true),
      child: Stack(children: [
        Positioned(
          top: 6,
          left: 0,
          right: 0,
          child: Text('VISA · $year', textAlign: TextAlign.center, style: TextStyle(fontSize: 7, letterSpacing: 2, fontWeight: FontWeight.w700, color: ctx.ink.withValues(alpha: .45))),
        ),
        if (n == 0)
          Center(child: Text(tr('올해 찍은 도장이 아직 없어요', 'No stamps yet this year'), style: TextStyle(fontSize: 9, color: ctx.ink.withValues(alpha: .45)))),
        ...children,
        if (stamps.length > _max)
          Positioned(
            right: 10,
            bottom: 6,
            child: Text(tr('외 ${stamps.length - _max}개', '+${stamps.length - _max} more'), style: TextStyle(fontSize: 7, color: ctx.ink.withValues(alpha: .5))),
          ),
      ]),
    );
  }
}
