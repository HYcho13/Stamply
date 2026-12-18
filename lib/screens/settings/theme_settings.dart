import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../l10n/lang.dart';
import '../../models/models.dart';
import '../../services/media_files.dart';
import '../../state/app_settings.dart';
import '../../state/trip_store.dart';
import '../../widgets/color_picker.dart';
import '../../widgets/dot_color_picker.dart';
import '../../widgets/glass.dart';
import '../../widgets/gradient_picker.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/liquid_glass.dart';
import '../../widgets/look.dart';
import '../../widgets/time_pill.dart';
import '../../widgets/trip_background.dart';
import '../share/trip_share_sheet.dart';
import '../user/settings_ui.dart';

export '../../widgets/trip_background.dart' show TripBackground;

enum _SetTab { schedule, collage, postcards, share }

/// 이 여행 꾸미기: 스케줄·콜라주·엽서 탭마다 포인트 색과 배경(기본/색상/이미지/엽서/프리셋),
/// 그리고 공유 폴더. 네 묶음이 한 화면에 위아래로 이어지고, 위의 탭 바는 목차처럼
/// 누르면 그 묶음으로 스크롤하고, 스크롤하면 지금 보이는 묶음으로 알약이 따라간다.
class ThemeSettings extends StatefulWidget {
  const ThemeSettings({super.key});
  @override
  State<ThemeSettings> createState() => _ThemeSettingsState();
}

class _ThemeSettingsState extends State<ThemeSettings> {
  final _scroll = ScrollController();
  final _keys = {for (final s in _SetTab.values) s: GlobalKey()};
  final _viewport = GlobalKey();

  /// 포인트 색 창을 열어 둔 동안 고르고 있는 색(미리보기에만 바로 보이고, 창을 닫으면 저장)
  final _liveAccent = <_SetTab, Color>{};

  /// 탭 바 알약 위치(0~3, 묶음 사이를 지날 때는 소수)
  final _page = ValueNotifier<double>(0);

  static TripTab _tabOf(_SetTab s) => switch (s) { _SetTab.collage => TripTab.collage, _SetTab.postcards => TripTab.postcards, _ => TripTab.schedule };

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_syncPage);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _page.dispose();
    super.dispose();
  }

  /// 묶음마다 스크롤 안에서의 윗변 위치. 마지막 묶음들이 끝까지 못 올라오면 스크롤 끝으로 친다.
  void _syncPage() {
    final view = _viewport.currentContext?.findRenderObject() as RenderBox?;
    if (view == null || !_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    final pos = _scroll.position;
    final tops = <double>[];
    for (final s in _SetTab.values) {
      final box = _keys[s]!.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) return;
      final y = box.localToGlobal(Offset.zero, ancestor: view).dy + pos.pixels;
      tops.add(math.min(y - _sectionGap, pos.maxScrollExtent));
    }
    // 윗변이 화면 위에 닿은 묶음이 지금 묶음, 다음 묶음까지 가는 동안 알약도 그만큼 미끄러진다
    final o = pos.pixels + 1;
    var page = 0.0;
    for (var i = 0; i < tops.length; i++) {
      if (o < tops[i]) break;
      final next = i + 1 < tops.length ? tops[i + 1] : double.infinity;
      page = next.isFinite && next > tops[i] ? i + ((o - tops[i]) / (next - tops[i])).clamp(0.0, 1.0) : i.toDouble();
    }
    _page.value = page;
  }

  static const _sectionGap = 30.0;

  void _go(_SetTab t) {
    final ctx = _keys[t]!.currentContext;
    if (ctx == null || !_scroll.hasClients) return;
    final view = _viewport.currentContext!.findRenderObject() as RenderBox;
    final box = ctx.findRenderObject() as RenderBox;
    final y = box.localToGlobal(Offset.zero, ancestor: view).dy + _scroll.offset - _sectionGap;
    _scroll.animateTo(y.clamp(0.0, _scroll.position.maxScrollExtent), duration: const Duration(milliseconds: 560), curve: Curves.easeOutCubic);
  }

  void _update(TripTab tab, void Function(TabTheme t) f) {
    final store = TripScope.read(context);
    final t = store.themes[tab]!.copy();
    f(t);
    store.setTheme(tab, t);
  }

  /// 사진을 골라 배경으로. 골랐으면 true.
  Future<bool> _pickImage(TripTab tab) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (x == null) return false;
    // 문서 폴더 media/로 복사하고 상대 경로를 저장한다(앱 업데이트 뒤에도 찾을 수 있게)
    final dest = await MediaFiles.instance.import(x.path, prefix: 'bg_${tab.name}');
    final dark = await _isDark(MediaFiles.instance.resolve(dest));
    if (!mounted) return false;
    _update(tab, (t) => t
      ..mode = BgMode.image
      ..imagePath = dest
      ..imageDark = dark);
    return true;
  }

  /// 사진을 12x12로 줄여 평균 밝기로 어두운 배경인지 판단
  Future<bool> _isDark(String path) async {
    final codec = await ui.instantiateImageCodec(await File(path).readAsBytes(), targetWidth: 12, targetHeight: 12);
    final img = (await codec.getNextFrame()).image;
    final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var l = 0.0;
    for (var i = 0; i < data.lengthInBytes; i += 4) {
      l += (.2126 * data.getUint8(i) + .7152 * data.getUint8(i + 1) + .0722 * data.getUint8(i + 2)) / 255;
    }
    return l / (data.lengthInBytes / 4) < .5;
  }

  Future<void> _custom(Color start, List<Color> swatches, ValueChanged<Color> onPick, {bool alpha = true, bool bottom = false}) async {
    final c = await showGlassColorPicker(context, start, swatches: swatches.take(5).toList(), alpha: alpha, bottom: bottom);
    if (c != null && mounted) onPick(c);
  }

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final look = TripLook.of(context);
    final ink = look.onBg, ink2 = look.onBgSoft;
    final photos = [for (final c in store.cards) ...c.card!.media];
    // 묶음 크기가 바뀌면(배경 종류 전환 등) 알약 위치도 다시 맞춘다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncPage();
    });
    // 위: 스케줄·콜라주·엽서·공유 유리 탭 바(제목과의 간격은 여행 화면의 탭 바–제목과 같은 14),
    // 아래: 네 묶음이 한 번에 이어지는 스크롤. 탭 바와 첫 묶음 사이는 30.
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: ValueListenableBuilder<double>(
          valueListenable: _page,
          builder: (_, page, __) => _Tabs(page: page, onPick: _go),
        ),
      ),
      Expanded(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            _syncPage();
            return false;
          },
          child: SingleChildScrollView(
            key: _viewport,
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, _sectionGap, 20, 48),
            child: SettingsDark(
              dark: look.dark,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final st in _SetTab.values) ...[
                if (st != _SetTab.schedule) const SizedBox(height: 44),
                Column(
                  key: _keys[st],
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _section(st, ink),
                    if (st == _SetTab.share)
                      TripShareSection(tripId: store.trip.id, title: store.title, onLeft: () => Navigator.of(context).maybePop())
                    else
                      ..._theme(st, store.themes[_tabOf(st)]!, photos, ink, ink2),
                  ],
                ),
              ],
            ]),
            ),
          ),
        ),
      ),
    ]);
  }

  /// 묶음 제목(스케줄·콜라주·엽서·공유)
  Widget _section(_SetTab st, Color ink) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 14),
        child: Text(_Tabs.labelOf(st), style: TripLook.of(context).glass(TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink, letterSpacing: -.3))),
      );

  /// 배경 기본 5색(밝은 3 + 어두운 2) + 직접 지정·그라데이션
  static const _bgs = [Color(0xFFF2F2F5), Color(0xFFF6F1E9), Color(0xFFE8EEF2), Color(0xFF1C1C1E), Color(0xFF24324A)];

  /// 아이폰 설정의 선택 화면처럼: 미리보기, 둥근 묶음 안 배경 종류(고른 줄에 체크), 종류별 세부 묶음
  List<Widget> _theme(_SetTab st, TabTheme t, List<MediaItem> photos, Color ink, Color ink2) {
    final appDark = appDarkOf(context);
    final look = TripLook.of(context);
    final tab = _tabOf(st);
    void update(void Function(TabTheme t) f) => _update(tab, f);
    // 콜라주 탭은 엽서 배경 대신 프리셋(격자·종이·칠판·자동 추출)
    final last = st == _SetTab.collage ? (BgMode.preset, tr('프리셋', 'Presets')) : (BgMode.cards, tr('엽서', 'Postcards'));
    final modes = [(BgMode.none, tr('기본', 'Default')), (BgMode.color, tr('색상', 'Color')), (BgMode.image, tr('이미지', 'Image')), last];
    final options = _modeOptions(st, t, photos);
    return [
      // 포인트 색은 미리보기 오른쪽 아래의 색 고르기 하나로 고른다.
      // 고른 색은 배경 밝기에 맞춰 명암이 자동으로 바뀐다(TripLook.accent).
      _Preview(
        tab: st,
        theme: _liveAccent[st] == null ? t : (t.copy()..accent = _liveAccent[st]),
        photos: photos,
        appDark: appDark,
        onAccent: (c) => update((x) => x.accent = c),
        onAccentPreview: (c) {
          if (mounted) setState(() => c == null ? _liveAccent.remove(st) : _liveAccent[st] = c);
        },
      ),
      const SizedBox(height: 24),
      SettingsGroup(children: [
        for (final (m, l) in modes)
          SettingsTile(
            label: l,
            // 이미지 줄: 고른 사진을 작게 보여주고, 누르면 바로 사진을 고른다(따로 '이미지 고르기' 줄 없음)
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              if (m == BgMode.image && t.imagePath != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.file(File(MediaFiles.instance.resolve(t.imagePath!)), width: 30, height: 30, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
              ],
              AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: t.mode == m ? 1 : 0,
                child: Icon(Icons.check_rounded, size: 22, color: look.panelInk),
              ),
            ]),
            onTap: () async {
              if (m == BgMode.image) {
                final picked = await _pickImage(tab);
                // 고르지 않고 닫았으면 전에 고른 사진으로 돌아간다
                if (!picked && t.imagePath != null) update((x) => x.mode = BgMode.image);
              } else {
                update((x) => x.mode = m);
              }
            },
          ),
      ]),
      // 배경 종류를 바꾸면 아래 칸이 부드럽게 늘고 줄어든다
      AnimatedSize(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topLeft, children: [...prev, if (cur != null) cur]),
          child: Column(
            key: ValueKey(t.mode),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (options.isNotEmpty) ...[const SizedBox(height: 22), SettingsGroup(children: options)],
              // 사진 배경(이미지·엽서)은 흐림 정도를 고를 수 있다
              if (t.mode == BgMode.image || t.mode == BgMode.cards) ...[const SizedBox(height: 22), SettingsGroup(children: [_blur(t, update)])],
            ],
          ),
        ),
      ),
    ];
  }

  /// 배경 종류별 세부 묶음의 줄들(없으면 빈 목록)
  List<Widget> _modeOptions(_SetTab st, TabTheme t, List<MediaItem> photos) {
    final appDark = appDarkOf(context);
    final look = TripLook.of(context);
    final ink = look.panelInk, ink2 = look.panelInk2;
    final tab = _tabOf(st);
    void update(void Function(TabTheme t) f) => _update(tab, f);
    return [
      if (t.mode == BgMode.preset)
        SizedBox(
          height: 114,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(14, 14, 4, 0), children: [
            for (final p in BgPreset.values)
              GestureDetector(
                onTap: () => update((x) => x.preset = p),
                child: Container(
                  width: 78,
                  margin: const EdgeInsets.only(right: 10),
                  child: Column(children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: t.preset == p ? ink : Colors.transparent, width: 2),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: TripBackground(theme: TabTheme(mode: BgMode.preset, preset: p), photos: photos, appDark: appDark),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(bgPresetNames[p]!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: ink2)),
                  ]),
                ),
              ),
          ]),
        ),
      if (t.mode == BgMode.color)
        // 색 칸 옆에 그라데이션 칸: 누르면 그라데이션으로 바뀌고 색상·스타일 팝오버가 열린다
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: _Swatches(
            colors: _bgs,
            current: t.color,
            ink: ink,
            gradientOn: t.hasGradient,
            gradient: gradientOf(_gradientSeed(t)),
            onPick: (c) => update((x) => x
              ..color = c
              ..gradient = false),
            onCustom: () => _custom(t.color, _bgs, (c) => update((x) => x
              ..color = c
              ..gradient = false)),
            onGradient: () => _openGradient(tab, t),
          ),
        ),
    ];
  }

  /// 배경 블러 묶음(아이폰 설정의 음량 칸처럼): 위에 이름과 값, 아래에 작은 아이콘 · 슬라이더 · 큰 아이콘
  Widget _blur(TabTheme t, void Function(void Function(TabTheme t) f) update) {
    final look = TripLook.of(context);
    final soft = look.dark ? const Color(0xFF8E8E93) : const Color(0xFF8A8A8E);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(tr('배경 블러', 'Background blur'), style: TextStyle(fontSize: 17, color: soft))),
          Text('${t.blur.round()}', style: TextStyle(fontSize: 17, color: soft)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.blur_on_rounded, size: 18, color: soft),
          const SizedBox(width: 6),
          Expanded(
            child: CupertinoSlider(
              value: t.blur,
              max: 30,
              activeColor: look.panelInk,
              thumbColor: Colors.white,
              onChanged: (v) => update((x) => x.blur = v.roundToDouble()),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.blur_on_rounded, size: 27, color: soft),
        ]),
      ]),
    );
  }

  /// 그라데이션 칸 미리보기용: 두 번째 색이 없으면 어울리는 색을 붙인다
  static TabTheme _gradientSeed(TabTheme t) {
    final g = t.copy()..gradient = true;
    g.color2 ??= companionColor(g.color);
    return g;
  }

  Future<void> _openGradient(TripTab tab, TabTheme t) async {
    final seed = _gradientSeed(t);
    _update(tab, (x) => x
      ..gradient = true
      ..color2 = seed.color2);
    await showGradientPicker(
      context,
      theme: seed,
      swatches: _bgs.take(5).toList(),
      onChanged: (g) => _update(tab, (x) {
        setGradientColors(x, g.gradientColors);
        x
          ..gradient = true
          ..angle = g.angle
          ..radial = g.radial;
      }),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.page, required this.onPick});

  /// 스크롤로 본 지금 묶음(0~3, 묶음 사이에선 소수): 흰 알약이 스크롤을 따라 미끄러진다
  final double page;
  final ValueChanged<_SetTab> onPick;
  static List<(_SetTab, String)> get _labels => [(_SetTab.schedule, tr('스케줄', 'Schedule')), (_SetTab.collage, tr('콜라주', 'Collage')), (_SetTab.postcards, tr('엽서', 'Postcards')), (_SetTab.share, tr('공유', 'Share'))];
  static String labelOf(_SetTab t) => _labels.firstWhere((e) => e.$1 == t).$2;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    final dark = look.dark;
    final n = _labels.length;
    // 시안의 .set-tabs: 머리글 세그먼트와 같은 유리(높이 36, 고른 칸은 흰 알약)
    // 상단 바: 리퀴드 글래스
    return LiquidGlassContainer(
      radius: 12,
      dark: dark,
      tintOpacity: dark ? .32 : .4,
      padding: const EdgeInsets.all(2),
      child: SizedBox(
              height: 32,
              child: LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth / n;
                return Stack(children: [
                  Positioned(
                    left: page.clamp(0.0, n - 1.0) * w,
                    width: w,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: dark ? Colors.white.withValues(alpha: .24) : Colors.white.withValues(alpha: .95),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: dark ? null : [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 4, offset: const Offset(0, 1))],
                      ),
                    ),
                  ),
                  Row(children: [
                    for (final (t, l) in _labels)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onPick(t),
                          child: Center(
                            child: Text(l, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: dark ? const Color(0xFFF5F5F7) : TripLook.ink)),
                          ),
                        ),
                      ),
                  ]),
                ]);
              }),
      ),
    );
  }
}

/// 탭마다 그 탭에 실제로 쓰이는 요소로 보여주는 미리보기
class _Preview extends StatelessWidget {
  const _Preview({required this.tab, required this.theme, required this.photos, required this.appDark, required this.onAccent, required this.onAccentPreview});

  final _SetTab tab;
  final TabTheme theme;
  final List<MediaItem> photos;
  final bool appDark;

  /// 오른쪽 아래 포인트 색 고르기
  final ValueChanged<Color> onAccent;

  /// 창에서 고르는 동안의 색(닫히면 null)
  final ValueChanged<Color?> onAccentPreview;
  @override
  Widget build(BuildContext context) {
    final look = TripLook(theme: theme, appDark: appDark, child: const SizedBox());
    final ink = look.onBg;
    // 미리보기 칸 경계: 바깥으로 옅게 드리운 그림자(배경이 앱 배경과 같아도 칸이 보이게)
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: appDark ? .45 : .07), blurRadius: 3, offset: const Offset(0, 1)),
          BoxShadow(color: Colors.black.withValues(alpha: appDark ? .5 : .1), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 132,
        child: Stack(fit: StackFit.expand, children: [
          TripBackground(theme: theme, photos: photos, appDark: appDark),
          look.wrap(switch (tab) {
            _SetTab.collage => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final (i, r) in [(0, -.08), (1, .07)])
                  Transform.rotate(
                    angle: r,
                    child: Container(
                      width: 58,
                      height: 74,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .7), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: 10, offset: const Offset(0, 5))]),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(fit: StackFit.expand, children: [
                        if (photos.length > i) Image(image: photos[i].isAsset ? AssetImage(photos[i].path) as ImageProvider : FileImage(File(MediaFiles.instance.resolve(photos[i].path))), fit: BoxFit.cover),
                        if (i == 0)
                          Positioned(
                            right: 4,
                            top: 4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(color: const Color(0xD11D1D1F), borderRadius: BorderRadius.circular(8)),
                              child: const Text('2', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                            ),
                          ),
                      ]),
                    ),
                  ),
                const SizedBox(width: 10),
                Glass(
                  radius: 14,
                  tint: look.glassTint,
                  opacity: look.dark ? .3 : .6,
                  padding: const EdgeInsets.all(4),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    for (final (i, ic) in [(0, Icons.collections_outlined), (1, Icons.view_day_outlined), (2, Icons.grid_view_rounded)])
                      Container(
                        width: 26,
                        height: 22,
                        margin: const EdgeInsets.all(1),
                        decoration: BoxDecoration(color: i == 0 ? look.accent : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                        child: Icon(ic, size: 14, color: i == 0 ? look.onAccent : look.panelInk),
                      ),
                  ]),
                ),
              ]),
            _SetTab.postcards => Stack(alignment: Alignment.center, children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('11.03', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: ink)),
                  Container(
                    width: 120,
                    height: 76,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: const Color(0xFFE9E9EC),
                    child: photos.isEmpty ? null : Image(image: photos.first.isAsset ? AssetImage(photos.first.path) as ImageProvider : FileImage(File(MediaFiles.instance.resolve(photos.first.path))), fit: BoxFit.cover),
                  ),
                  Text('13:30', style: TextStyle(fontSize: 12, color: look.onBgSoft)),
                ]),
                Positioned(
                  bottom: 8,
                  child: Glass(
                    radius: 11,
                    tint: look.glassTint,
                    opacity: look.dark ? .3 : .55,
                    shadow: false,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    child: Text('3 / 13', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: look.panelInk)),
                  ),
                ),
              ]),
            _ => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Glass(
                  radius: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  tint: look.glassTint,
                  opacity: look.dark ? .3 : .62,
                  child: Text(tr('미리보기', 'Preview'), style: TextStyle(color: look.panelInk)),
                ),
                const SizedBox(width: 12),
                const TimePill(time: '11:00', selected: true),
                const SizedBox(width: 12),
                Container(width: 30, height: 10, decoration: BoxDecoration(color: look.accent, borderRadius: BorderRadius.circular(5))),
              ]),
          }),
          // 포인트 색: 예전 여권 세계지도의 색 단추와 같은 모양(두 배 크기)
          Positioned(
            right: 10,
            bottom: 10,
            child: DotColorPicker(
              current: theme.accentOrDefault,
              shown: look.accent,
              // 창 위쪽 빠른 색 다섯 칸: 기본(밝은 배경 검정, 어두운 배경 흰색) + 빨강·주황·초록·파랑
              swatches: [look.dark ? const Color(0xFFF5F5F7) : TripLook.ink, const Color(0xFFFF3B30), const Color(0xFFFF9500), const Color(0xFF34C759), const Color(0xFF007AFF)],
              label: tr('포인트 색', 'Accent color'),
              scale: 2,
              onPick: onAccent,
              onPreview: onAccentPreview,
            ),
          ),
        ]),
      ),
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.colors,
    required this.current,
    required this.onPick,
    required this.onCustom,
    required this.ink,
    this.gradient,
    this.gradientOn = false,
    this.onGradient,
  });
  final List<Color> colors;
  final Color current;
  final ValueChanged<Color> onPick;
  final VoidCallback onCustom;
  final Color ink;

  /// 있으면 색 칸 끝에 그라데이션 칸을 둔다
  final Gradient? gradient;
  final bool gradientOn;
  final VoidCallback? onGradient;

  @override
  Widget build(BuildContext context) {
    // 한 줄에 모두 들어가게: 칸이 많거나 폭이 좁으면 지름을 줄인다(시안: 지름 34, 간격 8)
    final count = colors.length + 1 + (gradient != null ? 1 : 0);
    return LayoutBuilder(builder: (context, box) {
      final size = math.min(34.0, (box.maxWidth - 8 * (count - 1)) / count);
      // 카드 폭에 고르게 벌려 놓는다
      return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: _dots(size));
    });
  }

  List<Widget> _dots(double size) {
    final custom = !gradientOn && !colors.contains(current);
    Widget dot({required Widget child, required bool on, required VoidCallback onTap}) => GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: size,
            height: size,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? ink : Colors.transparent, width: 2)),
            child: ClipOval(child: child),
          ),
        );
    return [
      for (final c in colors)
        dot(
          on: !gradientOn && c == current,
          onTap: () => onPick(c),
          child: DecoratedBox(decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black.withValues(alpha: .08), width: .5))),
        ),
      dot(
        on: custom,
        onTap: onCustom,
        child: custom ? ColoredBox(color: current) : const DecoratedBox(decoration: BoxDecoration(gradient: rainbowSweep)),
      ),
      if (gradient != null)
        dot(
          on: gradientOn,
          onTap: onGradient ?? () {},
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(gradient: gradient, border: Border.all(color: Colors.black.withValues(alpha: .08), width: .5), shape: BoxShape.circle),
            // 그라데이션을 고른 상태면 조절 아이콘: 다시 누르면 색·스타일을 바꾼다
            child: AnimatedOpacity(
              opacity: gradientOn ? 1 : 0,
              duration: const Duration(milliseconds: 240),
              child: const Center(child: LineIcon(LineIcons.sliders, size: 16, color: Colors.white)),
            ),
          ),
        ),
    ];
  }
}

