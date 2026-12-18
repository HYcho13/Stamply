import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/lang.dart';
import '../../models/collage_deco.dart';
import '../../models/models.dart';
import '../../services/media_files.dart';
import '../../services/music.dart';
import '../../services/sticker_tools.dart';
import '../../state/app_settings.dart';
import '../../state/trip_store.dart';
import '../../widgets/color_picker.dart';
import '../../widgets/dot_color_picker.dart';
import '../../widgets/glass.dart';
import '../../widgets/header_blur.dart';
import '../../widgets/liquid_glass.dart';
import '../../widgets/line_icon.dart';
import '../../widgets/look.dart';
import '../../widgets/media_view.dart';
import 'collage_layout.dart';
import 'deco_paint.dart';
import 'journey_map.dart';
import 'media_viewer.dart';
import '../../widgets/motion.dart';

enum _Tool { move, draw, sticker, music }

/// 선택한 것: 엽서 사진(키) 또는 꾸미기 항목
class _Sel {
  const _Sel.photo(this.key) : item = null;
  const _Sel.item(this.item) : key = null;
  final String? key;
  final DecoItem? item;
  bool same(_Sel? o) => o != null && o.key == key && o.item == item;
}

/// 판 위의 자리: 가운데, 크기, 기울기(도)
class _Geo {
  const _Geo(this.c, this.size, this.rot);
  final Offset c;
  final Size size;
  final double rot;
  static _Geo lerp(_Geo a, _Geo b, double t) => _Geo(Offset.lerp(a.c, b.c, t)!, Size.lerp(a.size, b.size, t)!, a.rot + (b.rot - a.rot) * t);
}

/// 꾸미기 글자의 모양: 글꼴 이름([decoFonts])에 맞춘 글자 스타일
TextStyle decoTextStyle(String font, double size, Color? color) {
  final c = color ?? const Color(0xFF1D1D1F);
  return switch (font) {
    'bold' => TextStyle(fontSize: size, fontWeight: FontWeight.w800, height: 1.2, color: c),
    'thin' => TextStyle(fontSize: size, fontWeight: FontWeight.w300, height: 1.2, color: c),
    'serif' => TextStyle(fontSize: size, fontWeight: FontWeight.w500, height: 1.2, color: c, fontFamily: 'serif', fontFamilyFallback: const ['Noto Serif CJK KR', 'AppleMyungjo', 'Georgia']),
    'mono' => TextStyle(fontSize: size, fontWeight: FontWeight.w500, height: 1.2, color: c, fontFamily: 'monospace', fontFamilyFallback: const ['Courier', 'Menlo']),
    'dotum' => TextStyle(fontSize: size, fontWeight: FontWeight.w700, height: 1.2, color: c, fontFamily: 'YiSunShinDotum'),
    _ => TextStyle(fontSize: size, fontWeight: FontWeight.w600, height: 1.2, color: c),
  };
}

/// 콜라주 탭: 엽서 사진이 장소별로 두 열에 촘촘히 모인다. 끌어서 이동, 두 손가락으로 확대.
/// 왼쪽 아래에서 콜라주·날짜별·격자 보기를 바꾸고, 오른쪽 아래 연필로 꾸미기를 시작한다.
/// 사진을 꾹 누르면 바로 꾸미기로 들어가 그 사진을 옮긴다.
class CollageView extends StatefulWidget {
  const CollageView({super.key, this.topInset = 0});

  /// 화면 전체에 깔릴 때 머리글(탭 바·제목)이 덮는 위쪽 높이. 처음 맞출 때 판을 이 아래에 둔다.
  final double topInset;
  @override
  State<CollageView> createState() => _CollageViewState();
}

class _CollageViewState extends State<CollageView> with TickerProviderStateMixin {
  late CollageDeco _deco;
  CollageMode _mode = CollageMode.collage;

  /// 지도로 보기(여정 지도). 켜져 있으면 판 대신 지도와 일정 목록이 보인다.
  bool _map = false;

  /// 지도로 보기에서 보기 방식 막대를 펼쳤는지(접히면 지도 아이콘 하나만 오른쪽에 남는다)
  bool _barOpen = false;
  CollageLayout? _base;
  CollageLayout? _flat;
  String _sig = '';

  // 보기(판 → 화면): 화면 = 판 × _scale + _pan
  Offset _pan = Offset.zero;
  double _scale = 1;
  Size _viewport = Size.zero;
  bool _fitPending = true;
  final _canvasKey = GlobalKey();

  // 보기 전환 모핑
  late final _morph = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  Map<String, _Geo> _from = {};

  // 처음 나타날 때 하나씩 튀어나오기, 가만히 있을 때 둥둥 떠 있기
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  late final _float = AnimationController(vsync: this, duration: const Duration(seconds: 7));

  // 꾸미기
  bool _editing = false;

  /// 꾸미기 들어가기·나오기: 연필 단추가 도구 막대로 펼쳐지고, 완료 단추가 떠오른다
  late final _edit = AnimationController(vsync: this, duration: const Duration(milliseconds: 560));

  // 글자 입력: 한 번에 하나만. 새 글자는 다 적고 나가야 판에 붙고, 비어 있으면 사라진다.
  DecoItem? _typing;
  bool _typingNew = false;
  bool _textOpts = false;
  final _tc = TextEditingController();
  final _tf = FocusNode();
  _Tool _tool = _Tool.move;
  _Sel? _sel;
  Brush _brush = Brush.pen;
  final _inks = {Brush.pen: const Color(0xFF1D1D1F), Brush.marker: const Color(0xFFFFCC00), Brush.crayon: const Color(0xFF1D1D1F), Brush.pencil: const Color(0xFF1D1D1F), Brush.eraser: const Color(0xFF1D1D1F)};
  final _sizes = {Brush.pen: 4.0, Brush.marker: 12.0, Brush.crayon: 9.0, Brush.pencil: 3.0, Brush.eraser: 10.0};
  final _redo = <Stroke>[];
  bool _paletteMin = false, _paletteMore = false;
  Timer? _sizeTimer;
  Stroke? _drawing;
  int _inkRev = 0;
  bool _trash = false;
  List<Color> _suggest = const [];

  // 음악 위젯 입력
  final _mLink = TextEditingController(), _mTitle = TextEditingController(), _mArtist = TextEditingController();
  String? _mPlat;
  String? _mCover;
  bool? _mOk;
  Timer? _mTimer;

  Timer? _saveTimer;

  // 두 손가락 확대·이동
  Offset _gFocal = Offset.zero;
  double _gScale = 1;
  Offset _gPan = Offset.zero;

  @override
  void initState() {
    super.initState();
    _deco = CollageDeco.decode(TripScope.read(context).trip.deco);
    // 모션 줄이기면 튀어나오지 않고 바로 놓인다
    if (Motion.reduce) {
      _intro.value = 1;
    } else {
      _intro.forward();
    }
    _mLink.addListener(_onLink);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.loop(_float, context); // 모션 줄이기면 멈춘다
  }

  @override
  void didUpdateWidget(CollageView old) {
    super.didUpdateWidget(old);
    if (old.topInset != widget.topInset) _fitPending = true;
  }

  @override
  void dispose() {
    _morph.dispose();
    _edit.dispose();
    _tc.dispose();
    _tf.dispose();
    _intro.dispose();
    _float.dispose();
    _mLink.dispose();
    _mTitle.dispose();
    _mArtist.dispose();
    _mTimer?.cancel();
    _sizeTimer?.cancel();
    if (_saveTimer?.isActive ?? false) {
      _saveTimer!.cancel();
      _saveNow();
    }
    super.dispose();
  }

  // ── 저장 ─────────────────────────────────────────

  void _changed() {
    setState(() {});
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _saveNow);
  }

  void _saveNow() => TripScope.read(context).saveDeco(_deco.encode());

  // ── 배치 ─────────────────────────────────────────

  void _ensureLayout(List<TripItem> cards) {
    final sig = [for (final c in cards) '${c.id}/${c.place}/${c.card!.media.length}/${c.day}${c.time}'].join('|');
    if (sig == _sig && _base != null) return;
    _sig = sig;
    _base = collageLayout(cards);
    _flat = _mode == CollageMode.collage ? null : flatLayout(_base!.slots, _mode);
    _fitPending = true;
  }

  CollageLayout get _layout => _flat ?? _base!;

  /// 사진 한 장의 지금 자리(꾸미기 반영)
  _Geo _geoOf(PhotoSlot s) {
    final r = s.rect;
    if (_mode != CollageMode.collage) return _Geo(r.center, r.size, s.rot);
    final e = _deco.photos[s.key];
    if (e == null) return _Geo(r.center, r.size, s.rot);
    final sq = isSquareShape(e.shape);
    final w = r.width * e.scale, h = (sq ? r.width : r.height) * e.scale;
    return _Geo(r.center + Offset(e.dx, e.dy), Size(w, h), s.rot + e.rot);
  }

  _Geo _shownGeo(PhotoSlot s) {
    final to = _geoOf(s);
    if (!_morph.isAnimating) return to;
    final from = _from[s.key];
    if (from == null) return to;
    return _Geo.lerp(from, to, Curves.easeInOutCubic.transform(_morph.value));
  }

  /// 보기 전환 막대에서 켜진 버튼인지(null은 지도)
  bool _on(CollageMode? m) => m == null ? _map : !_map && m == _mode;

  void _setMap(bool on) {
    if (on == _map) return;
    if (_editing) _setEditing(false);
    HapticFeedback.selectionClick();
    setState(() {
      _map = on;
      _barOpen = false;
    });
  }

  /// 막대의 지도 버튼: 지도로 들어가거나, 지도에서는 막대를 접고 펼친다
  void _onMapButton() {
    if (!_map) {
      _setMap(true);
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _barOpen = !_barOpen);
  }

  void _setMode(CollageMode m) {
    if (_map) {
      _setMap(false);
      if (m == _mode) return;
    }
    if (m == _mode) {
      _fit(animate: true);
      return;
    }
    if (_editing) _setEditing(false);
    _from = {for (final s in _layout.slots) s.key: _shownGeo(s)};
    setState(() {
      _mode = m;
      _flat = m == CollageMode.collage ? null : flatLayout(_base!.slots, m);
    });
    _morph.forward(from: 0);
    _fit(animate: true);
  }

  /// 사진이 실제로 놓인 곳(기울어진 모서리 포함)에 맞춰 판을 화면에 맞춘다
  void _fit({bool animate = false}) {
    final vw = _viewport.width;
    if (vw == 0 || _base == null) return;
    var x0 = 1e9, y0 = 1e9, x1 = -1e9;
    for (final s in _layout.slots) {
      final g = _geoOf(s);
      final r = g.rot * math.pi / 180;
      final cw = (g.size.width * math.cos(r)).abs() + (g.size.height * math.sin(r)).abs();
      final ch = (g.size.width * math.sin(r)).abs() + (g.size.height * math.cos(r)).abs();
      x0 = math.min(x0, g.c.dx - cw / 2);
      y0 = math.min(y0, g.c.dy - ch / 2);
      x1 = math.max(x1, g.c.dx + cw / 2);
    }
    if (_mode != CollageMode.collage) y0 = math.min(y0, 40);
    x0 -= 14;
    y0 -= 14;
    x1 += 14;
    final bw = math.max(200.0, x1 - x0);
    final s = math.min(1.0, (vw - 24) / bw);
    final pan = Offset((vw - bw * s) / 2 - x0 * s, widget.topInset + 12 - y0 * s);
    if (!animate) {
      _scale = s;
      _pan = pan;
      return;
    }
    final fromS = _scale, fromP = _pan;
    final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    final curve = CurvedAnimation(parent: c, curve: Curves.easeOutCubic);
    c.addListener(() => setState(() {
          _scale = fromS + (s - fromS) * curve.value;
          _pan = Offset.lerp(fromP, pan, curve.value)!;
        }));
    c.forward().whenComplete(c.dispose);
  }

  Offset _toBoard(Offset global) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final local = box?.globalToLocal(global) ?? global;
    return (local - _pan) / _scale;
  }

  // ── 층 순서 ───────────────────────────────────────

  int _photoZ(PhotoSlot s) => _mode == CollageMode.collage ? (_deco.photos[s.key]?.z ?? s.z) : s.z;
  int get _inkZ => _deco.inkZ ?? 3000;
  int _itemZ(DecoItem it) => it.z ?? 4001 + _deco.items.indexOf(it);

  /// 선택한 것을 맨 앞/앞/뒤/맨 뒤로. 모든 층에 10, 12, 14… 순서를 다시 매긴다.
  void _layer(int dir, {bool end = false}) {
    final sel = _sel;
    if (sel == null) return;
    final layers = <(Object, int)>[
      for (final s in _base!.slots) (s.key, _photoZ(s)),
      ('ink', _inkZ),
      for (final it in _deco.items) (it, _itemZ(it)),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final me = sel.key ?? sel.item!;
    final i = layers.indexWhere((l) => l.$1 == me);
    if (i < 0) return;
    final x = layers.removeAt(i);
    final j = end ? (dir > 0 ? layers.length : 0) : (i + dir).clamp(0, layers.length);
    layers.insert(j, x);
    for (var n = 0; n < layers.length; n++) {
      final z = 10 + n * 2;
      final o = layers[n].$1;
      if (o == 'ink') {
        _deco.inkZ = z;
      } else if (o is String) {
        _deco.photo(o).z = z;
      } else if (o is DecoItem) {
        o.z = z;
      }
    }
    _changed();
  }

  // ── 꾸미기 상태 ────────────────────────────────────

  void _setEditing(bool on) {
    if (!on && _typing != null) _closeTyping();
    if (Motion.of(context)) {
      _edit.value = on ? 1 : 0;
    } else if (on) {
      _edit.forward();
    } else {
      _edit.reverse();
    }
    setState(() {
      _editing = on;
      _tool = _Tool.move;
      _sel = null;
      _trash = false;
    });
  }

  void _select(_Sel? s) {
    setState(() {
      _sel = s;
      if (s != null && _tool != _Tool.move) _tool = _Tool.move;
    });
    _loadSuggest();
  }

  /// 선택한 사진의 대표색을 추천 색으로
  Future<void> _loadSuggest() async {
    final k = _sel?.key;
    if (k == null) return;
    final slot = _base!.slots.where((s) => s.key == k).firstOrNull;
    if (slot == null) return;
    final cols = await _paletteOf(slot.media);
    if (mounted) setState(() => _suggest = cols);
  }

  Future<List<Color>> _paletteOf(MediaItem m) async {
    try {
      final bytes = m.isAsset ? (await rootBundle.load(m.path)).buffer.asUint8List() : await File(MediaFiles.instance.resolve(m.path)).readAsBytes();
      if (m.isVideo) return const [];
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 48, targetHeight: 48);
      final img = (await codec.getNextFrame()).image;
      final d = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      final groups = <int, List<int>>{};
      for (var i = 0; i < d.lengthInBytes; i += 4) {
        final k = ((d.getUint8(i) >> 4) << 8) | ((d.getUint8(i + 1) >> 4) << 4) | (d.getUint8(i + 2) >> 4);
        final g = groups.putIfAbsent(k, () => [0, 0, 0, 0]);
        g[0]++;
        g[1] += d.getUint8(i);
        g[2] += d.getUint8(i + 1);
        g[3] += d.getUint8(i + 2);
      }
      final all = groups.values.toList()..sort((a, b) => b[0].compareTo(a[0]));
      final out = <Color>[];
      for (final g in all) {
        final c = Color.fromARGB(255, g[1] ~/ g[0], g[2] ~/ g[0], g[3] ~/ g[0]);
        if (out.every((q) => ((c.r - q.r).abs() + (c.g - q.g).abs() + (c.b - q.b).abs()) > .35)) out.add(c);
        if (out.length >= 3) break;
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// 새로 붙이는 것은 늘 맨 위(그려 둔 잉크와 다른 항목보다 앞)
  int get _topZ {
    var z = _inkZ;
    for (final s in _base?.slots ?? const <PhotoSlot>[]) {
      z = math.max(z, _photoZ(s));
    }
    for (final it in _deco.items) {
      z = math.max(z, _itemZ(it));
    }
    return z + 2;
  }

  DecoItem _add(DecoItem it) {
    it.z = _topZ;
    _deco.items.add(it);
    _tool = _Tool.move;
    _sel = _Sel.item(it);
    _changed();
    return it;
  }

  /// 지금 화면 가운데의 판 좌표
  Offset get _center => (Offset(_viewport.width / 2, (widget.topInset + _viewport.height) / 2) - _pan) / _scale;

  /// 도구 막대의 글자: 새 글자 하나를 판 가운데에 적기 시작한다(이미 적는 중이면 그대로)
  void _startText() {
    if (_typing != null) return;
    final dark = TripLook.of(context).dark;
    _openTyping(DecoItem(kind: DecoKind.text, x: _center.dx, y: _center.dy, size: 28, color: dark ? Colors.white : const Color(0xFF1D1D1F)), isNew: true);
  }

  void _editText(DecoItem it) => _openTyping(it, isNew: false);

  void _openTyping(DecoItem it, {required bool isNew}) {
    setState(() {
      _typing = it;
      _typingNew = isNew;
      _textOpts = false;
      _tool = _Tool.move;
      _sel = isNew ? null : _Sel.item(it);
    });
    _tc.text = it.text;
    _tc.selection = TextSelection.collapsed(offset: it.text.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _typing == it) _tf.requestFocus();
    });
  }

  /// 글자 입력 마치기: 적은 게 없으면 그 글자는 사라진다
  void _closeTyping() {
    final it = _typing;
    if (it == null) return;
    final t = _tc.text.trim();
    _tf.unfocus();
    _typing = null;
    if (t.isEmpty) {
      _deco.items.remove(it);
      if (_sel?.item == it) _sel = null;
    } else {
      it.text = t;
      if (_typingNew && !_deco.items.contains(it)) {
        it.z = _topZ;
        _deco.items.add(it);
      }
      _sel = _Sel.item(it);
    }
    _changed();
  }

  Future<String?> _pickImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 88);
    if (x == null) return null;
    return MediaFiles.instance.import(x.path, prefix: 'deco');
  }

  Future<double> _aspectOf(String rel) async {
    final codec = await ui.instantiateImageCodec(await File(MediaFiles.instance.resolve(rel)).readAsBytes());
    final img = (await codec.getNextFrame()).image;
    return img.width / img.height;
  }

  Future<void> _addPhoto() async {
    final p = await _pickImage();
    if (p == null) return;
    final ar = await _aspectOf(p);
    _add(DecoItem(kind: DecoKind.photo, x: _center.dx, y: _center.dy, src: p, aspect: ar, size: 200));
  }

  Future<void> _addFileSticker() async {
    final p = await _pickImage();
    if (p == null) return;
    final ar = await _aspectOf(p);
    _add(DecoItem(kind: DecoKind.sticker, x: _center.dx, y: _center.dy, src: 'file:$p', aspect: ar, size: 120));
  }

  void _addSticker(String src, double size) => _add(DecoItem(kind: DecoKind.sticker, x: _center.dx, y: _center.dy, src: src, size: size, aspect: StickerPainter.aspectOf(src), rot: src.startsWith('tape:') ? -6 : 0));

  void _addChip(PhotoSlot s, ChipType type) {
    final g = _geoOf(s);
    final txt = switch (type) {
      ChipType.place => s.item.place.isNotEmpty ? s.item.place : (s.item.text.length > 14 ? s.item.text.substring(0, 14) : s.item.text),
      ChipType.time => s.item.time.isEmpty ? '00:00' : s.item.time,
      ChipType.weather => '☀ 24°C',
    };
    final pos = switch (type) { ChipType.place => const Offset(-.5, .5), ChipType.time => const Offset(-.5, -.5), ChipType.weather => const Offset(.5, -.5) };
    final o = Offset(pos.dx * g.size.width * .8, pos.dy * g.size.height);
    _add(DecoItem(kind: DecoKind.chip, chip: type, x: g.c.dx + o.dx, y: g.c.dy + o.dy, text: txt, size: 96, at: s.key, ox: o.dx, oy: o.dy));
  }

  Future<void> _saveToPack(DecoItem it) async {
    final app = AppScope.read(context);
    String? path;
    if (it.kind == DecoKind.text) {
      path = await StickerTools.renderText(it.text, it.color ?? const Color(0xFF1D1D1F));
    } else if (it.src.startsWith('emoji:')) {
      path = await StickerTools.renderText(it.src.substring(6), const Color(0xFF1D1D1F));
    } else if (it.src.startsWith('file:')) {
      path = await StickerTools.shrink(it.src.substring(5));
    }
    if (path == null) return;
    app.update((s) => s.stickers = [path!, ...s.stickers].take(40).toList());
    if (mounted) ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(tr('내 스티커에 저장했어요', 'Saved to my stickers')), duration: const Duration(seconds: 2)));
  }

  Future<void> _cutout(DecoItem it) async {
    final src = it.src.substring(5);
    final out = await StickerTools.cutout(src);
    it.src = 'file:$out';
    _changed();
  }

  // ── 음악 ─────────────────────────────────────────

  void _onLink() {
    _mTimer?.cancel();
    _mTimer = Timer(const Duration(milliseconds: 400), () async {
      final raw = _mLink.text.trim();
      final plat = Music.platform(raw);
      setState(() {
        _mPlat = plat;
        _mOk = raw.isEmpty ? null : (plat == null ? false : null);
      });
      if (plat == null) return;
      final g = Music.guess(raw, plat);
      if (g != null) {
        if (_mTitle.text.isEmpty && g.title.isNotEmpty) _mTitle.text = g.title;
        if (_mArtist.text.isEmpty && g.artist.isNotEmpty) _mArtist.text = g.artist;
        _mCover ??= g.cover;
      }
      try {
        final r = await Music.fetch(raw, plat);
        if (!mounted || _mLink.text.trim() != raw) return;
        setState(() {
          if (r.title.isNotEmpty) _mTitle.text = r.title;
          if (r.artist.isNotEmpty) _mArtist.text = r.artist;
          _mCover = r.cover ?? _mCover;
          _mOk = true;
        });
        // 링크로 곡명·가수를 모두 얻으면 바로 위젯을 만든다
        if (_mTitle.text.trim().isNotEmpty && _mArtist.text.trim().isNotEmpty) _addMusic();
      } catch (_) {
        if (mounted && _mLink.text.trim() == raw) setState(() => _mOk = false);
      }
    });
  }

  void _addMusic() {
    final t = _mTitle.text.trim(), a = _mArtist.text.trim();
    if (t.isEmpty || a.isEmpty) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(tr('곡명과 아티스트를 모두 적어주세요', 'Add both a song title and an artist')), duration: const Duration(seconds: 2)));
      return;
    }
    _add(DecoItem(kind: DecoKind.music, x: _center.dx, y: _center.dy, text: t, artist: a, cover: _mCover, url: _mPlat == null ? '' : _mLink.text.trim(), platform: _mPlat ?? '', size: 96));
    _mLink.clear();
    _mTitle.clear();
    _mArtist.clear();
    _mCover = null;
    _mPlat = null;
    _mOk = null;
  }

  // ── 제스처 ────────────────────────────────────────

  void _onScaleStart(ScaleStartDetails d) {
    _gFocal = d.localFocalPoint;
    _gScale = _scale;
    _gPan = _pan;
    if (_editing && _tool == _Tool.draw && d.pointerCount == 1) {
      final st = Stroke(brush: _brush, color: _inks[_brush]!, width: _sizes[_brush]!, points: [(d.localFocalPoint - _pan) / _scale]);
      _deco.strokes.add(st);
      _redo.clear();
      setState(() => _drawing = st);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (_drawing != null) {
      if (d.pointerCount > 1) {
        // 두 손가락이 되면 그리던 획을 버리고 확대로
        _deco.strokes.remove(_drawing);
        _drawing = null;
      } else {
        _drawing!.points.add((d.localFocalPoint - _pan) / _scale);
        setState(() => _inkRev++);
        return;
      }
    }
    setState(() {
      final ns = (_gScale * d.scale).clamp(.35, 3.0);
      // 손가락 아래 판의 점이 그대로 손가락 아래에 있도록
      final boardPt = (_gFocal - _gPan) / _gScale;
      _scale = ns;
      _pan = d.localFocalPoint - boardPt * ns;
      _clampPan();
    });
  }

  void _onScaleEnd(ScaleEndDetails d) {
    if (_drawing != null) {
      _drawing = null;
      _changed();
    }
  }

  void _clampPan() {
    const m = 80.0;
    final bw = boardWidth * _scale, bh = _layout.height * _scale;
    _pan = Offset(_pan.dx.clamp(m - bw, math.max(m - bw, _viewport.width - m)), _pan.dy.clamp(m - bh, math.max(m - bh, _viewport.height - m)));
  }

  // ── 화면 ─────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final store = TripScope.of(context);
    final look = TripLook.of(context);
    final cards = store.cards;
    if (cards.isEmpty) {
      return Center(child: Text(tr('엽서를 쓰면 그 사진들이 여기 모여요', 'Photos from your postcards gather here'), style: TextStyle(color: look.onBgSoft, fontSize: 15)));
    }
    _ensureLayout(cards);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(builder: (context, box) {
      final vp = box.biggest;
      if (vp != _viewport) {
        _viewport = vp;
        _fitPending = true;
      }
      if (_fitPending) {
        _fitPending = false;
        _fit();
      }
      return Stack(children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 380),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _map ? JourneyMapView(key: const ValueKey('map'), topInset: widget.topInset, bottomInset: bottom + 80) : _canvas(look),
          ),
        ),
        // 머리글 흐림: 판 위, 단추 아래에 깐다(제목 줄의 완료 단추가 흐려지지 않게)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: widget.topInset + 36,
          child: IgnorePointer(child: HeaderBlur(solid: widget.topInset, tint: look.dark ? Colors.black : Colors.white)),
        ),
        // 보기 방식(콜라주·격자·지도): 꾸미기에 들어가면 왼쪽으로 물러나며 사라진다.
        // 지도로 보기에서는 지도 아이콘 하나로 접혀 오른쪽(꾸미기 단추 자리)으로 간다.
        AnimatedBuilder(
          animation: _edit,
          builder: (_, child) {
            final t = Curves.easeOutCubic.transform(_edit.value);
            if (t >= 1) return const SizedBox.shrink();
            return Positioned(
              left: 18,
              right: 18,
              bottom: bottom + 26,
              child: IgnorePointer(
                ignoring: _editing,
                child: Opacity(
                  opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                  child: Transform.translate(offset: Offset(-24 * t, 0), child: Transform.scale(scale: 1 - .08 * t, alignment: Alignment.centerLeft, child: child)),
                ),
              ),
            );
          },
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _map && !_barOpen ? 1.0 : 0.0),
            duration: Motion.reduce ? Duration.zero : const Duration(milliseconds: 560),
            curve: Curves.easeOutCubic,
            builder: (context, fold, _) => TweenAnimationBuilder<double>(
              // 지도로 보기에서는 오른쪽에 붙는다: 펼쳐도 지도 버튼이 손가락 아래 그대로 있고 왼쪽으로 열린다
              tween: Tween(end: _map ? 1.0 : 0.0),
              duration: Motion.reduce ? Duration.zero : const Duration(milliseconds: 560),
              curve: Curves.easeOutCubic,
              builder: (context, side, _) => Align(
                alignment: Alignment(-1 + 2 * side, 0),
                // 떠 있는 보기 방식 막대: 리퀴드 글래스
                child: LiquidGlassContainer(
                  radius: 24,
                  dark: look.dark,
                  tintOpacity: .3,
                  padding: const EdgeInsets.all(4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (final (m, ic, l) in [
                      (CollageMode.collage, LineIcons.lmCollage, tr('콜라주 보기', 'Collage')),
                      (CollageMode.grid, LineIcons.lmGrid, tr('격자 보기', 'Grid')),
                      (null, LineIcons.lmMap, tr('지도로 보기', 'Map')),
                    ])
                      _barButton(look, m, ic, l, fold: m == null ? 0 : fold),
                  ]),
                ),
              ),
            ),
          ),
        ),
        // 꾸미기 연필 → 도구 막대: 연필 단추가 그 자리에서 옆으로 늘어나며 도구 막대가 된다
        // 글자를 적는 동안은 도구 막대를 숨긴다(키보드와 함께 올라와 글자 줄 뒤에 비친다)
        if (_typing == null && (_editing || (!_map && _mode == CollageMode.collage))) AnimatedBuilder(animation: _edit, builder: (_, __) => _editMorph(look, bottom, vp.width)),
        // 떠 있는 도구 창(그리기·스티커·음악·선택한 것의 도구): 바뀔 때 부드럽게 올라오고 사라진다
        Positioned(left: 0, right: 0, bottom: bottom + 26 + _barH + 10, child: _floating(look)),
        // 완료: 여행 제목과 같은 높이, 오른쪽. 꾸미기에 들어가면 살짝 튀어나오며 나타난다
        AnimatedBuilder(
          animation: _edit,
          builder: (context, child) {
            final v = ((_edit.value - .25) / .75).clamp(0.0, 1.0);
            if (v <= 0) return const SizedBox.shrink();
            final titleH = MediaQuery.textScalerOf(context).scale(32) * 1.15;
            final top = math.max(MediaQuery.paddingOf(context).top, widget.topInset - titleH / 2 - 22);
            return Positioned(
              top: top,
              right: 16,
              child: IgnorePointer(
                ignoring: !_editing,
                child: Opacity(opacity: v, child: Transform.scale(scale: .55 + .45 * Curves.easeOutBack.transform(v), child: child)),
              ),
            );
          },
          child: _RoundGlass(icon: LineIcons.check, label: tr('완료', 'Done'), onTap: () => _setEditing(false)),
        ),
        // 순서 단추: 무언가를 고르면 완료 단추 아래로 펼쳐진다
        Positioned(
          top: math.max(MediaQuery.paddingOf(context).top, widget.topInset - MediaQuery.textScalerOf(context).scale(32) * 1.15 / 2 - 22) + 44 + 10,
          right: 16, // 유리 기둥(42)의 가운데를 완료 단추(44, 오른쪽 17)에 맞춘다
          child: AnimatedSwitcher(
            duration: Motion.duration(const Duration(milliseconds: 360)),
            reverseDuration: Motion.duration(const Duration(milliseconds: 220)),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (cur, prev) => Stack(alignment: Alignment.topCenter, children: [...prev, if (cur != null) cur]),
            transitionBuilder: (child, a) => FadeTransition(opacity: a, child: SizeTransition(sizeFactor: a, alignment: Alignment.topCenter, child: child)),
            child: _editing && _sel != null && _typing == null ? KeyedSubtree(key: const ValueKey('layers'), child: _layerColumn(look)) : const SizedBox(key: ValueKey('none'), width: 42),
          ),
        ),
        // 글자 입력
        if (_typing != null) Positioned.fill(child: _typingLayer(look)),
      ]);
    });
  }

  /// 보기 방식 막대의 버튼 하나. [fold]가 1이면 폭이 0으로 접혀 사라진다(지도 버튼은 접히지 않는다).
  Widget _barButton(TripLook look, CollageMode? m, LineIconData ic, String label, {required double fold}) {
    final on = _on(m);
    final btn = Tooltip(
      message: label,
      child: GestureDetector(
        onTap: () => m == null ? _onMapButton() : _setMode(m),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: on ? look.accent : Colors.transparent, shape: BoxShape.circle),
          child: Center(child: LineIcon(ic, size: 22, color: on ? look.onAccent : look.panelInk)),
        ),
      ),
    );
    if (m == null) return btn;
    return IgnorePointer(
      ignoring: fold > .5,
      child: ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: 1 - fold,
          child: Opacity(
            opacity: (1 - fold * 1.6).clamp(0.0, 1.0),
            child: Padding(padding: const EdgeInsets.only(right: 2), child: btn),
          ),
        ),
      ),
    );
  }

  /// 콜라주 판(확대·이동·꾸미기)
  Widget _canvas(TripLook look) => KeyedSubtree(
        key: const ValueKey('board'),
        child: Stack(children: [
          Positioned.fill(
            key: _canvasKey,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_editing && _sel != null) _select(null);
              },
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: _onScaleEnd,
              // 판은 화면보다 크므로 Stack 밖으로 넘치게 두고 Transform으로 줄인다
              // (넘친 부분도 눌리도록 OverflowBox 대신 Positioned + Transform을 쓴다)
              child: AnimatedBuilder(
                animation: Listenable.merge([_morph, _intro]),
                builder: (context, _) => Stack(clipBehavior: Clip.hardEdge, children: [
                  const Positioned.fill(child: SizedBox()),
                  Positioned(
                    left: _pan.dx,
                    top: _pan.dy,
                    width: boardWidth,
                    height: _layout.height,
                    child: Transform.scale(scale: _scale, alignment: Alignment.topLeft, child: _board(look)),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      );

  Widget _board(TripLook look) {
    final l = _layout;
    final layers = <(int, Widget)>[];
    final slots = l.slots;
    for (var i = 0; i < slots.length; i++) {
      layers.add((_photoZ(slots[i]), _photo(slots[i], i, look)));
    }
    if (_mode == CollageMode.collage) {
      // 그림은 콜라주 보기에만 그린 그림이라 격자·지도 보기에서는 보이지 않는다
      layers.add((_inkZ, Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: InkPainter(_deco.strokes, revision: _inkRev)))))));
      for (var i = 0; i < _deco.items.length; i++) {
        if (_deco.items[i] == _typing) continue; // 고치는 동안은 입력 창에만 보인다
        layers.add((_itemZ(_deco.items[i]), _item(_deco.items[i], i, look)));
      }
    }
    layers.sort((a, b) => a.$1.compareTo(b.$1));
    final plain = TripScope.of(context).themes[TripTab.collage]!.mode == BgMode.none;
    return Stack(clipBehavior: Clip.none, children: [
      if (plain)
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: look.dark ? Colors.white.withValues(alpha: .04) : const Color(0xFFF8F8FA).withValues(alpha: .78),
              borderRadius: BorderRadius.circular(28),
            ),
            child: CustomPaint(painter: _GridPainter(look.dark)),
          ),
        ),
      for (final d in l.labels)
        Positioned(
          left: d.pos.dx,
          top: d.pos.dy,
          child: FadeTransition(
            opacity: _morph,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('DAY ${d.index + 1}', style: look.glass(TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: .5, color: look.onBg))),
              Text('${d.day.substring(5, 7)}.${d.day.substring(8, 10)}', style: TextStyle(fontSize: 14, color: look.onBgSoft, fontFeatures: const [ui.FontFeature.tabularFigures()])),
            ]),
          ),
        ),
      for (final (_, w) in layers) w,
      if (_editing && _sel != null && _typing == null) _selectionBox(look),
    ]);
  }

  Widget _photo(PhotoSlot s, int i, TripLook look) {
    final g = _shownGeo(s);
    final e = _mode == CollageMode.collage ? _deco.photos[s.key] : null;
    final shape = e?.shape ?? PhotoShape.round;
    final framed = shape == PhotoShape.polaroid || shape == PhotoShape.tornFrame;
    final seed = hashOf(s.key) % 97;
    // 처음 나타날 때: 아래에서 살짝 커지며 튀어나온다
    final it = ((_intro.value * 1400 - i * 38) / 680).clamp(0.0, 1.0);
    final pop = Curves.easeOutBack.transform(it);
    Widget media = Hero(tag: 'collage-${s.item.id}-${s.k}', child: MediaView(s.media));
    if (framed) {
      media = Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(8, 8, 8, shape == PhotoShape.polaroid ? 26 : 8),
        child: ClipRect(child: media),
      );
    }
    Widget photo = ClipPath(
      clipper: ShapeClipper(shape, seed),
      child: Stack(fit: StackFit.expand, children: [
        media,
        if (e?.crumple ?? false) IgnorePointer(child: CustomPaint(painter: CrumplePainter(seed))),
      ]),
    );
    photo = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(shape == PhotoShape.round ? 22 : 6),
        boxShadow: isSquareShape(shape) || shape == PhotoShape.torn ? null : [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 2, offset: const Offset(0, 1)), BoxShadow(color: Colors.black.withValues(alpha: .45), blurRadius: 30, offset: const Offset(0, 18), spreadRadius: -16)],
      ),
      child: photo,
    );
    return Positioned(
      left: g.c.dx - g.size.width / 2,
      top: g.c.dy - g.size.height / 2,
      width: g.size.width,
      height: g.size.height,
      child: AnimatedBuilder(
        animation: _float,
        builder: (_, child) {
          final t = _float.value * 2 * math.pi;
          final fy = _editing ? 0.0 : math.sin(t + i * 1.7) * 2.4;
          return Transform.translate(
            offset: Offset(0, fy + 30 * (1 - pop)),
            child: Transform.rotate(angle: g.rot * math.pi / 180, child: Transform.scale(scale: .84 + .16 * pop, child: Opacity(opacity: it, child: child))),
          );
        },
        child: GestureDetector(
          onTap: () {
            if (_editing) {
              if (_tool != _Tool.draw) _select(_Sel.photo(s.key));
            } else {
              Navigator.of(context).push(mediaViewerRoute(item: s.item, index: s.k, heroPrefix: 'collage'));
            }
          },
          onLongPress: _editing || _mode != CollageMode.collage
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  _setEditing(true);
                  _select(_Sel.photo(s.key));
                },
          onPanStart: _editing && _tool != _Tool.draw && _mode == CollageMode.collage ? (_) => _select(_Sel.photo(s.key)) : null,
          onPanUpdate: _editing && _tool != _Tool.draw && _mode == CollageMode.collage
              ? (d) {
                  final pe = _deco.photo(s.key);
                  pe.dx += d.delta.dx;
                  pe.dy += d.delta.dy;
                  // 붙어 있는 칩도 따라 움직인다
                  setState(() {});
                }
              : null,
          // 그리기 중에는 사진에 끌기 인식기를 하나도 두지 않는다(있으면 판의 획 그리기를 이겨서 사진 위에 안 그려졌다)
          onPanEnd: _editing && _tool != _Tool.draw && _mode == CollageMode.collage ? (_) => _changed() : null,
          child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
            photo,
            if (s.first && _mode == CollageMode.collage && !_editing)
              Positioned(
                top: -10,
                right: -10,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 26),
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xD11D1D1F), borderRadius: BorderRadius.circular(13)),
                  child: Text('${s.item.card!.media.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  /// 칩이 붙은 사진이 움직였으면 칩 자리도 맞춘다
  Offset _posOf(DecoItem it) {
    if (it.at != null) {
      final s = _base!.slots.where((x) => x.key == it.at).firstOrNull;
      if (s != null) {
        final c = _geoOf(s).c;
        return c + Offset(it.ox, it.oy);
      }
    }
    return Offset(it.x, it.y);
  }

  Size _sizeOf(DecoItem it) {
    switch (it.kind) {
      case DecoKind.text:
        final tp = TextPainter(text: TextSpan(text: it.text, style: decoTextStyle(it.font, it.size, null)), textDirection: TextDirection.ltr)..layout();
        return Size(tp.width + 8, tp.height + 4);
      case DecoKind.sticker:
        if (it.src.startsWith('emoji:')) return Size(it.size, it.size);
        return Size(it.size, it.size / it.aspect);
      case DecoKind.photo:
        final framed = it.shape == PhotoShape.polaroid || it.shape == PhotoShape.tornFrame;
        final h = isSquareShape(it.shape) ? it.size : it.size / it.aspect;
        return Size(it.size, h + (framed ? (it.shape == PhotoShape.polaroid ? 34 : 16) : 0));
      case DecoKind.chip:
        final fs = it.size / 6;
        final tp = TextPainter(text: TextSpan(text: it.text, style: TextStyle(fontSize: fs * .78, fontWeight: FontWeight.w500)), textDirection: TextDirection.ltr)..layout();
        return Size(tp.width + fs * (it.chip == ChipType.weather ? 1.5 : 2.6), fs * 1.75);
      case DecoKind.music:
        final fs = it.size / 6;
        return switch (it.style) { MusicStyle.card => Size(fs * 13, fs * 4.2), MusicStyle.compact => Size(fs * 10.5, fs * 2.9), MusicStyle.cover => Size(fs * 7.5, fs * 10) };
    }
  }

  Widget _item(DecoItem it, int i, TripLook look) {
    final p = _posOf(it);
    final sz = _sizeOf(it);
    final seed = (it.x * 7 + it.y * 13).round() % 900 + 7;
    Widget child = switch (it.kind) {
      DecoKind.text => Center(child: Text(it.text, style: decoTextStyle(it.font, it.size, it.color))),
      DecoKind.sticker => it.src.startsWith('emoji:')
          ? FittedBox(child: Text(it.src.substring(6)))
          : it.src.startsWith('file:')
              ? Image.file(File(MediaFiles.instance.resolve(it.src.substring(5))), fit: BoxFit.contain)
              : CustomPaint(painter: StickerPainter(it.src)),
      DecoKind.photo => _decoPhoto(it, seed),
      DecoKind.chip => _Chip(item: it, dark: look.dark),
      DecoKind.music => _MusicWidget(item: it),
    };
    return Positioned(
      left: p.dx - sz.width / 2,
      top: p.dy - sz.height / 2,
      width: sz.width,
      height: sz.height,
      child: Transform.rotate(
        angle: it.rot * math.pi / 180,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_editing) {
              if (it.kind == DecoKind.music && it.url.isNotEmpty) launchUrl(Uri.parse(it.url), mode: LaunchMode.externalApplication);
              return;
            }
            if (_tool == _Tool.draw) return;
            final was = _sel?.item == it;
            _select(_Sel.item(it));
            if (was && (it.kind == DecoKind.text || it.kind == DecoKind.chip)) _editText(it);
          },
          onPanStart: _editing && _tool != _Tool.draw ? (_) => _select(_Sel.item(it)) : null,
          onPanUpdate: _editing && _tool != _Tool.draw
              ? (d) {
                  if (it.at != null) {
                    it.ox += d.delta.dx;
                    it.oy += d.delta.dy;
                  }
                  it.x += d.delta.dx;
                  it.y += d.delta.dy;
                  setState(() {});
                }
              : null,
          onPanEnd: _editing && _tool != _Tool.draw ? (_) => _changed() : null,
          child: child,
        ),
      ),
    );
  }

  Widget _decoPhoto(DecoItem it, int seed) {
    final framed = it.shape == PhotoShape.polaroid || it.shape == PhotoShape.tornFrame;
    Widget img = Image.file(File(MediaFiles.instance.resolve(it.src)), fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    if (framed) img = Container(color: Colors.white, padding: EdgeInsets.fromLTRB(8, 8, 8, it.shape == PhotoShape.polaroid ? 26 : 8), child: ClipRect(child: img));
    return ClipPath(
      clipper: ShapeClipper(it.shape, seed),
      child: Stack(fit: StackFit.expand, children: [img, if (it.crumple) CustomPaint(painter: CrumplePainter(seed))]),
    );
  }

  /// 선택 상자: 점선 테두리, 오른쪽 아래 손잡이를 끌면 크기와 회전이 함께 바뀐다
  Widget _selectionBox(TripLook look) {
    final sel = _sel!;
    late Offset c;
    late Size sz;
    late double rot;
    if (sel.key != null) {
      final s = _base!.slots.where((x) => x.key == sel.key).firstOrNull;
      if (s == null) return const SizedBox();
      final g = _geoOf(s);
      c = g.c;
      sz = g.size;
      rot = g.rot;
    } else {
      final it = sel.item!;
      if (!_deco.items.contains(it)) return const SizedBox();
      c = _posOf(it);
      sz = _sizeOf(it);
      rot = it.rot;
    }
    const pad = 6.0;
    // 손잡이는 판을 줄여 봐도 화면에서 늘 같은 크기(판이 _scale배로 줄어 보이므로 거꾸로 키운다)
    final hd = 28 / _scale, m = hd / 2;
    final w = sz.width + pad * 2, h = sz.height + pad * 2;
    final accent = look.dark ? Colors.white : TripLook.ink; // 파란 선택 대신 무채색(애플 마크업처럼)
    final item = sel.item;
    Widget knob(IconData icon, Color fg) => Container(
          width: hd,
          height: hd,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: look.dark ? Colors.black.withValues(alpha: .12) : accent, width: 1.5 / _scale),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 6 / _scale, offset: Offset(0, 1 / _scale))],
          ),
          child: Icon(icon, size: 16 / _scale, color: fg),
        );
    // 손잡이가 상자 밖으로 반쯤 나오므로, 눌리도록 그만큼 더 큰 칸에 그린다
    return Positioned(
      left: c.dx - w / 2 - m,
      top: c.dy - h / 2 - m,
      width: w + m * 2,
      height: h + m * 2,
      child: Transform.rotate(
        angle: rot * math.pi / 180,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(left: m, top: m, right: m, bottom: m, child: IgnorePointer(child: CustomPaint(painter: _DashBox(accent, 1 / _scale)))),
          // 왼쪽 위: 지우기(엽서 사진은 지울 수 없어 없다)
          if (item != null)
            Positioned(
              left: 0,
              top: 0,
              child: Semantics(
                button: true,
                label: tr('삭제', 'Delete'),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _deco.items.remove(item);
                    _sel = null;
                    _changed();
                  },
                  child: knob(Icons.close_rounded, const Color(0xFFFF3B30)),
                ),
              ),
            ),
          // 오른쪽 아래: 끌면 크기와 회전이 함께 바뀐다
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => _handleStart(d.globalPosition, c),
              onPanUpdate: (d) => _handleMove(d.globalPosition, c),
              onPanEnd: (_) => _changed(),
              child: knob(Icons.sync_rounded, const Color(0xFF1D1D1F)),
            ),
          ),
        ]),
      ),
    );
  }

  double _h0d = 1, _h0a = 0, _h0s = 1, _h0r = 0;

  void _handleStart(Offset global, Offset c) {
    final p = _toBoard(global);
    _h0d = math.max(8, (p - c).distance);
    _h0a = math.atan2(p.dy - c.dy, p.dx - c.dx);
    final sel = _sel!;
    if (sel.key != null) {
      final e = _deco.photo(sel.key!);
      _h0s = e.scale;
      _h0r = e.rot;
    } else {
      _h0s = sel.item!.size;
      _h0r = sel.item!.rot;
    }
  }

  void _handleMove(Offset global, Offset c) {
    final p = _toBoard(global);
    final d = (p - c).distance, a = math.atan2(p.dy - c.dy, p.dx - c.dx);
    final dr = (a - _h0a) * 180 / math.pi;
    final sel = _sel!;
    setState(() {
      if (sel.key != null) {
        final e = _deco.photo(sel.key!);
        e.scale = (_h0s * d / _h0d).clamp(.3, 5.0);
        e.rot = _h0r + dr;
      } else {
        sel.item!.size = (_h0s * d / _h0d).clamp(10.0, 600.0);
        sel.item!.rot = _h0r + dr;
      }
    });
  }

  // ── 꾸미기 도구 막대 ─────────────────────────────────

  /// 도구 막대 높이: 콜라주 보기 방식 막대와 같다(단추 40 + 위아래 4)
  static const _barH = 48.0;

  /// 도구 막대 너비: 단추 다섯(48 + 2) + 양옆 4
  static const _toolW = 5 * 50.0 + 8;

  /// 연필 단추(44 동그라미, 오른쪽 아래) ↔ 도구 막대(가운데) 사이를 이어 그린다
  Widget _editMorph(TripLook look, double bottom, double vw) {
    final v = _edit.value;
    final t = Curves.easeInOutCubic.transform(v);
    final w = 44 + (_toolW - 44) * t;
    final h = 44 + (_barH - 44) * t;
    final right = 18 + ((vw - _toolW) / 2 - 18) * t;
    final pencilO = (1 - v * 2.5).clamp(0.0, 1.0);
    final toolsO = ((v - .35) / .65).clamp(0.0, 1.0);
    final pencil = LineIcons.pencil;
    return Positioned(
      right: right,
      // 보기 방식 막대와 가운데 높이를 맞춘다
      bottom: bottom + 26 + _barH / 2 - h / 2,
      width: w,
      height: h,
      child: Semantics(
        button: !_editing,
        label: _editing ? null : tr('꾸미기', 'Decorate'),
        child: LiquidGlassContainer(
          radius: h / 2,
          dark: look.dark,
          tintOpacity: .3 + ((look.dark ? .5 : .66) - .3) * t,
          pressDepth: _editing ? .02 : .08,
          onTap: _editing ? null : () => _setEditing(true),
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(children: [
              if (toolsO > 0)
                Positioned.fill(
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.centerRight,
                      minWidth: _toolW,
                      maxWidth: _toolW,
                      child: Opacity(opacity: toolsO, child: IgnorePointer(ignoring: !_editing, child: _toolRow(look))),
                    ),
                  ),
                ),
              if (pencilO > 0) Center(child: Opacity(opacity: pencilO, child: LineIcon(pencil, size: pencil.vw == 18 ? 18 : 22, color: look.panelInk))),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _toolRow(TripLook look) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _toolBtn(look, LineIcons.text, tr('텍스트', 'Text'), _typing != null, _startText),
          _toolBtn(look, LineIcons.draw, tr('그리기', 'Draw'), _tool == _Tool.draw, () => _toggleTool(_Tool.draw, look)),
          _toolBtn(look, LineIcons.sticker, tr('스티커', 'Stickers'), _tool == _Tool.sticker, () => _toggleTool(_Tool.sticker, look)),
          _toolBtn(look, LineIcons.photo, tr('사진', 'Photo'), false, _addPhoto),
          _toolBtn(look, LineIcons.music, tr('음악 위젯', 'Music widget'), _tool == _Tool.music, () => _toggleTool(_Tool.music, look)),
        ]),
      );

  void _toggleTool(_Tool t, TripLook look) => setState(() {
        _tool = _tool == t ? _Tool.move : t;
        _sel = null;
        // 어두운 배경에서는 기본 검정 잉크가 안 보이니 흰 잉크로 시작한다
        if (_tool == _Tool.draw && look.dark) {
          for (final b in const [Brush.pen, Brush.crayon, Brush.pencil]) {
            if (_inks[b]!.toARGB32() == 0xFF1D1D1F) _inks[b] = Colors.white;
          }
        }
      });

  /// 떠 있는 도구 창: 종류가 바뀌면 아래에서 살짝 올라오며 나타나고, 크기는 부드럽게 바뀐다
  Widget _floating(TripLook look) {
    final sub = _editing && _typing == null ? _subPanel(look) : null;
    final sel = _sel;
    final key = sub == null
        ? 'none'
        : '${_tool.name}/${sel == null ? '' : sel.key != null ? 'photo' : sel.item!.kind.name}';
    return AnimatedSize(
      duration: Motion.duration(const Duration(milliseconds: 340)),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: AnimatedSwitcher(
        duration: Motion.duration(const Duration(milliseconds: 320)),
        reverseDuration: Motion.duration(const Duration(milliseconds: 200)),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (cur, prev) => Stack(alignment: Alignment.bottomCenter, children: [...prev, if (cur != null) cur]),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, .14), end: Offset.zero).animate(a),
            child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(a), alignment: Alignment.bottomCenter, child: child),
          ),
        ),
        child: sub == null ? const SizedBox(key: ValueKey('none'), width: double.infinity) : KeyedSubtree(key: ValueKey(key), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: sub)),
      ),
    );
  }

  /// 글자 입력 화면: 판을 살짝 가리고 가운데에 글자를, 키보드 위에 글자 도구 줄을 띄운다
  Widget _typingLayer(TripLook look) {
    final it = _typing!;
    final pad = MediaQuery.paddingOf(context).bottom;
    final size = (it.size * _scale).clamp(24.0, 44.0);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _closeTyping();
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Motion.duration(const Duration(milliseconds: 300)),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child)),
        child: Stack(children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeTyping,
              child: ColoredBox(color: look.dark ? Colors.black.withValues(alpha: .5) : Colors.white.withValues(alpha: .6)),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: widget.topInset,
            bottom: pad + 10 + _barH + 12,
            child: Center(
              child: TextField(
                controller: _tc,
                focusNode: _tf,
                maxLines: null,
                textAlign: TextAlign.center,
                cursorColor: look.accent,
                style: it.kind == DecoKind.text ? decoTextStyle(it.font, size, it.color) : TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: look.panelInk),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isCollapsed: true,
                  hintText: tr('텍스트를 입력하세요', 'Enter text'),
                  hintStyle: TextStyle(fontSize: size, color: look.panelInk2.withValues(alpha: .6)),
                ),
              ),
            ),
          ),
          Positioned(left: 12, right: 12, bottom: pad + 10, child: Center(child: _typingBar(look, it))),
        ]),
      ),
    );
  }

  /// 글자 도구 줄: 글자 단추를 누르면 색·글꼴이 옆으로 펼쳐진다. 오른쪽 체크로 마친다.
  Widget _typingBar(TripLook look, DecoItem it) {
    final isText = it.kind == DecoKind.text;
    final opts = Row(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(width: 6),
      DotColorPicker(
        current: it.color ?? (look.dark ? Colors.white : const Color(0xFF1D1D1F)),
        swatches: [look.dark ? const Color(0xFFF5F5F7) : TripLook.ink, const Color(0xFFFF3B30), const Color(0xFFFF9500), const Color(0xFF34C759), const Color(0xFF007AFF)],
        label: tr('글자 색', 'Text color'),
        scale: 2.2,
        onPick: (c) {
          setState(() => it.color = c);
          _tf.requestFocus();
        },
      ),
      const SizedBox(width: 6),
      for (final f in decoFonts.entries)
        GestureDetector(
          onTap: () => setState(() => it.font = f.key),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: it.font == f.key ? look.panelInk : Colors.transparent, borderRadius: BorderRadius.circular(17)),
            child: Text(f.value, style: decoTextStyle(f.key, 14, it.font == f.key ? (look.dark ? const Color(0xFF1D1D1F) : Colors.white) : look.panelInk)),
          ),
        ),
      const SizedBox(width: 4),
    ]);
    return LiquidGlassContainer(
      radius: _barH / 2,
      dark: look.dark,
      tintOpacity: look.dark ? .5 : .66,
      reactive: false,
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: _barH - 8,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (isText) _toolBtn(look, LineIcons.text, tr('글자 색·글꼴', 'Text color & font'), _textOpts, () => setState(() => _textOpts = !_textOpts)),
          if (isText)
            Flexible(
              child: ClipRect(
                child: AnimatedAlign(
                  duration: Motion.duration(const Duration(milliseconds: 360)),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.centerLeft,
                  widthFactor: _textOpts ? 1 : 0,
                  child: AnimatedOpacity(
                    duration: Motion.duration(const Duration(milliseconds: 260)),
                    opacity: _textOpts ? 1 : 0,
                    child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: opts),
                  ),
                ),
              ),
            ),
          _toolBtn(look, LineIcons.check, tr('다 적었어요', 'Done'), true, _closeTyping),
        ]),
      ),
    );
  }

  Widget _toolBtn(TripLook look, LineIconData ic, String label, bool on, VoidCallback onTap) => Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 48,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(color: on ? look.panelInk : Colors.transparent, borderRadius: BorderRadius.circular(20)),
            child: Center(child: LineIcon(ic, size: 22, color: on ? (look.dark ? const Color(0xFF1D1D1F) : Colors.white) : look.panelInk)),
          ),
        ),
      );

  /// 꾸미기 판들의 리퀴드 글래스(도구 막대와 같은 유리). 밝은 배경은 조금 더 하얗게 해서 글자가 잘 읽히게.
  Widget _glass(TripLook look, Widget child, {double radius = 24, EdgeInsetsGeometry padding = const EdgeInsets.all(3)}) => LiquidGlassContainer(
        radius: radius,
        dark: look.dark,
        tintOpacity: look.dark ? .5 : .62,
        reactive: false,
        padding: padding,
        child: child,
      );

  /// 선택한 꾸미기의 도구 줄: 줄마다 유리 알약 하나, 가운데 정렬, 넘치면 알약 안에서 가로로 밀린다
  Widget _panel(TripLook look, List<Widget> rows) => Column(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, box) => Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: box.maxWidth - 20),
                child: _glass(
                  look,
                  SizedBox(
                    height: 42,
                    child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 2), child: rows[i]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ]);

  /// 유리 알약 안 단추: 꺼져 있으면 바탕 없이, 켜지면 잉크색 동그라미
  Color get _offBg => Colors.transparent;

  Widget _ic(TripLook look, LineIconData ic, String label, VoidCallback onTap, {bool on = false}) => Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(color: on ? look.panelInk : _offBg, shape: BoxShape.circle),
            child: Center(child: LineIcon(ic, size: 20, color: on ? (look.dark ? const Color(0xFF1D1D1F) : Colors.white) : look.panelInk)),
          ),
        ),
      );

  Widget _chipBtn(TripLook look, String label, VoidCallback onTap, {bool on = false}) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? look.panelInk : _offBg, borderRadius: BorderRadius.circular(17)),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? (look.dark ? const Color(0xFF1D1D1F) : Colors.white) : look.panelInk)),
        ),
      );

  /// 무지개 동그라미(자세히 선택): 앱의 다른 색 고르기와 같은 유리 색 고르기 창을 아래쪽에 띄운다
  Future<Color?> _moreColors(TripLook look, Color start) => showGlassColorPicker(
        context,
        start,
        title: tr('색 고르기', 'Pick a color'),
        alpha: false,
        bottom: true,
        swatches: [look.dark ? Colors.white : TripLook.ink, const Color(0xFFFF3B30), const Color(0xFFFF9500), const Color(0xFF34C759), const Color(0xFF007AFF)],
      );

  Widget _dots(TripLook look, Color? cur, ValueChanged<Color> onPick, {bool withSuggest = true}) {
    const base = [Color(0xFF1D1D1F), Color(0xFFFFFFFF), Color(0xFFFF5A5F), Color(0xFFFFB020), Color(0xFF2FB67C), Color(0xFF3B82F6)];
    Widget dot(Color c) => GestureDetector(
          onTap: () => onPick(c),
          child: Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
            decoration: BoxDecoration(
              color: c,
              shape: BoxShape.circle,
              border: Border.all(color: cur?.toARGB32() == c.toARGB32() ? look.panelInk : Colors.black.withValues(alpha: .12), width: cur?.toARGB32() == c.toARGB32() ? 2.5 : .6),
            ),
          ),
        );
    return Row(children: [
      for (final c in base) dot(c),
      if (withSuggest)
        for (final c in _suggest) dot(c),
      GestureDetector(
        onTap: () async {
          final c = await _moreColors(look, cur ?? const Color(0xFF1D1D1F));
          if (c != null) onPick(c);
        },
        child: Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(colors: [Color(0xFFFF3B30), Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF00C7BE), Color(0xFF007AFF), Color(0xFFAF52DE), Color(0xFFFF3B30)]),
          ),
        ),
      ),
    ]);
  }

  Widget? _subPanel(TripLook look) {
    final app = AppScope.of(context);
    if (_tool == _Tool.draw) return _drawPalette(look);
    if (_tool == _Tool.sticker) {
      final pack = app.stickers;
      return _panel(look, [
        Row(children: [
          _ic(look, LineIcons.plus, tr('내 이미지 불러오기', 'Add my image'), _addFileSticker),
          GestureDetector(
            onTap: () => _addSticker('tape:#FFB020', 150),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: SizedBox(width: 52, height: 16, child: CustomPaint(painter: StickerPainter('tape:#FFB020')))),
          ),
          for (final s in const ['pixel:#FF5A5F', 'star:#FFB020', 'heart:#FF8FB1'])
            GestureDetector(
              onTap: () => _addSticker(s, 84),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: SizedBox(width: 30, height: 28, child: CustomPaint(painter: StickerPainter(s)))),
            ),
          for (final e in const ['⭐', '💖', '🌸', '🍀', '☁️', '🌈', '✈️', '📍', '🍜', '🍣', '☕', '🎫', '📷', '🎵', '🌙', '🔥', '🍓', '🧸', '🎀', '💌', '🗼', '⛩️', '🌊', '🐾'])
            GestureDetector(
              onTap: () => _addSticker('emoji:$e', 64),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 5), child: Text(e, style: const TextStyle(fontSize: 24))),
            ),
        ]),
        if (pack.isNotEmpty)
          Row(children: [
            _ic(look, LineIcons.trash, tr('저장한 스티커 지우기', 'Delete saved stickers'), () => setState(() => _trash = !_trash), on: _trash),
            for (final p in pack)
              GestureDetector(
                onTap: () {
                  if (_trash) {
                    app.update((s) => s.stickers = [...s.stickers]..remove(p));
                    MediaFiles.instance.delete(p);
                  } else {
                    _add(DecoItem(kind: DecoKind.sticker, x: _center.dx, y: _center.dy, src: 'file:$p', size: 100));
                    _aspectOf(p).then((a) {
                      final it = _deco.items.lastOrNull;
                      if (it != null && it.src == 'file:$p') {
                        it.aspect = a;
                        _changed();
                      }
                    });
                  }
                },
                child: Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: _trash ? Border.all(color: const Color(0xFFFF3B30), width: 1.5) : null),
                  child: Image.file(File(MediaFiles.instance.resolve(p)), fit: BoxFit.contain),
                ),
              ),
          ]),
      ]);
    }
    if (_tool == _Tool.music) {
      // 긴 안내 문구는 잘리지 않고 좌우로 흐른다
      InputDecoration d(String h) => InputDecoration(
            hint: _Marquee(text: h, style: TextStyle(color: look.panelInk2, fontSize: 14)),
            isDense: true,
            filled: true,
            fillColor: look.dark ? Colors.white.withValues(alpha: .08) : Colors.white.withValues(alpha: .7),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          );
      final ts = TextStyle(color: look.panelInk, fontSize: 14);
      return _glass(
        look,
        radius: 22,
        padding: const EdgeInsets.all(10),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(child: TextField(controller: _mLink, style: ts, decoration: d(tr('곡 링크 붙여넣기 (Spotify, Apple Music, YouTube…)', 'Paste a song link (Spotify, Apple Music, YouTube…)')))),
            const SizedBox(width: 6),
            if (_mOk != null)
              Tooltip(
                message: _mOk! ? tr('링크를 확인했어요', 'Link found') : (_mPlat == null ? tr('지원하지 않는 링크예요', 'This link isn’t supported') : tr('정보를 가져오지 못했어요, 직접 적어주세요', 'Couldn’t load the details, please type them in')),
                child: Icon(_mOk! ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded, size: 20, color: _mOk! ? const Color(0xFF34C759) : const Color(0xFFFF9500)),
              ),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: TextField(controller: _mTitle, style: ts, decoration: d(tr('곡명', 'Song title')))),
            const SizedBox(width: 6),
            Expanded(child: TextField(controller: _mArtist, style: ts, decoration: d(tr('아티스트', 'Artist')))),
            const SizedBox(width: 6),
            _ic(look, LineIcons.plus, tr('음악 위젯 붙이기', 'Add music widget'), _addMusic, on: true),
          ]),
        ]),
      );
    }
    final sel = _sel;
    if (sel == null) return null;
    if (sel.key != null || sel.item!.kind == DecoKind.photo) {
      final pe = sel.key != null ? _deco.photo(sel.key!) : null;
      final it = sel.item;
      final shape = pe?.shape ?? it!.shape;
      final crumple = pe?.crumple ?? it!.crumple;
      final slot = sel.key == null ? null : _base!.slots.where((s) => s.key == sel.key).firstOrNull;
      return _panel(look, [
        Row(children: [
          for (final sh in PhotoShape.values)
            _chipBtn(look, photoShapeNames[sh]!, () {
              if (pe != null) pe.shape = sh;
              if (it != null) it.shape = sh;
              _changed();
            }, on: shape == sh),
          _ic(look, LineIcons.crumple, tr('구겨진 종이', 'Crumpled paper'), () {
            if (pe != null) pe.crumple = !pe.crumple;
            if (it != null) it.crumple = !it.crumple;
            _changed();
          }, on: crumple),
        ]),
        if (slot != null)
          Row(children: [
            _ic(look, LineIcons.pinBig, tr('장소 칩 추가', 'Add place chip'), () => _addChip(slot, ChipType.place)),
            _ic(look, LineIcons.clock, tr('시간 칩 추가', 'Add time chip'), () => _addChip(slot, ChipType.time)),
            _ic(look, LineIcons.sun, tr('날씨 칩 추가', 'Add weather chip'), () => _addChip(slot, ChipType.weather)),
            const SizedBox(width: 8),
            _ic(look, LineIcons.reset, tr('원래대로', 'Reset'), () {
              _deco.photos.remove(sel.key);
              _changed();
            }),
          ]),
      ]);
    }
    final it = sel.item!;
    switch (it.kind) {
      case DecoKind.chip:
        return _panel(look, [
          Row(children: [
            _chipBtn(look, tr('자동', 'Auto'), () {
              it.color = null;
              _changed();
            }, on: it.color == null),
            _dots(look, it.color, (c) {
              it.color = c;
              _changed();
            }),
          ]),
          Row(children: [_ic(look, LineIcons.text, tr('글자 고치기', 'Edit text'), () => _editText(it))]),
        ]);
      case DecoKind.music:
        return _panel(look, [
          Row(children: [
            for (final (m, l) in [(MusicStyle.card, tr('카드', 'Card')), (MusicStyle.compact, tr('컴팩트', 'Compact')), (MusicStyle.cover, tr('커버', 'Cover'))])
              _chipBtn(look, l, () {
                it.style = m;
                _changed();
              }, on: it.style == m),
          ]),
        ]);
      case DecoKind.sticker:
        final file = it.src.startsWith('file:'), savable = !it.src.startsWith('tape:') && !it.src.contains(':#');
        if (!file && !savable) return null; // 순서는 완료 단추 아래 줄에서
        return _panel(look, [
          Row(children: [
            if (file) _ic(look, LineIcons.cut, tr('배경 지우기', 'Remove background'), () => _cutout(it)),
            if (savable) _ic(look, LineIcons.star, tr('내 스티커에 저장', 'Save to my stickers'), () => _saveToPack(it)),
          ]),
        ]);
      default:
        // 글자 색·글꼴은 글자를 고칠 때(글자 단추를 누르면 펼쳐지는 줄에서) 바꾼다
        return _panel(look, [
          Row(children: [
            _ic(look, LineIcons.text, tr('글자 고치기', 'Edit text'), () => _editText(it)),
          ]),
        ]);
    }
  }

  /// 선택한 것의 순서(맨 앞·앞·뒤·맨 뒤): 완료 단추 아래로 세로로 펼쳐진다
  Widget _layerColumn(TripLook look) => _glass(
        look,
        Column(mainAxisSize: MainAxisSize.min, children: [
          for (final (i, (ic, l, dir, end)) in [
            (LineIcons.front, tr('맨 앞으로', 'Bring to front'), 1, true),
            (LineIcons.up, tr('앞으로', 'Bring forward'), 1, false),
            (LineIcons.down, tr('뒤로', 'Send backward'), -1, false),
            (LineIcons.toBack, tr('맨 뒤로', 'Send to back'), -1, true),
          ].indexed)
            Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : 4), child: _ic(look, ic, l, () => _layer(dir, end: end))),
        ]),
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 3),
      );

  /// 아이폰 메모 마크업 같은 팔레트: 실행 취소·다시 실행, 도구(펜·형광펜·크레용·색연필·지우개), 색 2×3, 더 보기(굵기)
  Widget _drawPalette(TripLook look) {
    final colors = [look.dark ? Colors.white : const Color(0xFF1D1D1F), const Color(0xFF3B82F6), const Color(0xFF34C759), const Color(0xFFFFCC00), const Color(0xFFFF3B30)];
    final cur = _inks[_brush]!;
    final custom = !colors.any((c) => c.toARGB32() == cur.toARGB32());
    return Column(mainAxisSize: MainAxisSize.min, children: [
      // 굵기: 더 보기(…)를 누르면 그 바로 위로 세로 막대가 솟아오르고, 고르고 나면 다시 들어간다
      Align(
        alignment: Alignment.centerRight,
        child: AnimatedSize(
          duration: Motion.duration(const Duration(milliseconds: 300)),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomRight,
          child: AnimatedSwitcher(
            duration: Motion.duration(const Duration(milliseconds: 260)),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .6, end: 1.0).animate(a), alignment: Alignment.bottomCenter, child: child)),
            child: !_paletteMore
                ? const SizedBox(key: ValueKey('closed'), width: 52)
                : Padding(
                    key: const ValueKey('open'),
                    // 팔레트 오른쪽 … 단추(48 폭, 안쪽 여백 8) 바로 위
                    padding: const EdgeInsets.only(bottom: 8, right: 10),
                    child: _glass(
                      look,
                      radius: 22,
                      padding: const EdgeInsets.fromLTRB(0, 10, 0, 6),
                      SizedBox(
                        width: 44,
                        height: 200,
                        child: Column(children: [
                          Text('${(_sizes[_brush]! / 24 * 100).round()}', // 펜 그림 아래 숫자와 같은 눈금
                               style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: look.panelInk, fontFeatures: const [ui.FontFeature.tabularFigures()])),
                          Expanded(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Slider(
                                value: _sizes[_brush]!,
                                min: 1,
                                max: 24,
                                onChanged: (v) => setState(() => _sizes[_brush] = v),
                                onChangeStart: (_) => _sizeTimer?.cancel(),
                                onChangeEnd: (_) {
                                  _sizeTimer?.cancel();
                                  _sizeTimer = Timer(const Duration(milliseconds: 700), () {
                                    if (mounted) setState(() => _paletteMore = false);
                                  });
                                },
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
          ),
        ),
      ),
      _glass(
        look,
        radius: 26,
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        Column(mainAxisSize: MainAxisSize.min, children: [
          GestureDetector(
            onTap: () => setState(() => _paletteMin = !_paletteMin),
            child: Container(width: 36, height: 5, margin: const EdgeInsets.only(bottom: 4, top: 2), decoration: BoxDecoration(color: look.panelInk2.withValues(alpha: .5), borderRadius: BorderRadius.circular(3))),
          ),
          if (!_paletteMin)
            SizedBox(
              height: 74,
              child: Row(children: [
                IconButton(
                  tooltip: tr('되돌리기', 'Undo'),
                  onPressed: _deco.strokes.isEmpty
                      ? null
                      : () {
                          _redo.add(_deco.strokes.removeLast());
                          _changed();
                        },
                  icon: Icon(Icons.undo_rounded, color: look.panelInk),
                ),
                IconButton(
                  tooltip: tr('다시 실행', 'Redo'),
                  onPressed: _redo.isEmpty
                      ? null
                      : () {
                          _deco.strokes.add(_redo.removeLast());
                          _changed();
                        },
                  icon: Icon(Icons.redo_rounded, color: look.panelInk),
                ),
                Expanded(
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    for (final b in Brush.values)
                      Tooltip(
                        message: brushNames[b]!,
                        child: GestureDetector(
                          onTap: () => setState(() => _brush = b),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            width: 24,
                            height: 78,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            transform: Matrix4.translationValues(0, b == _brush ? 0 : 18, 0),
                            child: CustomPaint(painter: BrushToolPainter(b, _inks[b]!, _sizes[b]!, dark: look.dark)),
                          ),
                        ),
                      ),
                  ]),
                ),
                Opacity(
                  opacity: _brush == Brush.eraser ? .3 : 1,
                  child: SizedBox(
                    width: 72,
                    child: Wrap(spacing: 4, runSpacing: 4, children: [
                      for (final c in colors)
                        GestureDetector(
                          onTap: () => setState(() => _inks[_brush] = c),
                          child: Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: c.toARGB32() == cur.toARGB32() ? look.panelInk : Colors.transparent, width: 2)),
                          ),
                        ),
                      GestureDetector(
                        onTap: () async {
                          final c = await _moreColors(look, cur);
                          if (c != null) setState(() => _inks[_brush] = c);
                        },
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: custom ? Border.all(color: look.panelInk, width: 2) : null,
                            gradient: const SweepGradient(colors: [Color(0xFFFF3B30), Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF00C7BE), Color(0xFF007AFF), Color(0xFFAF52DE), Color(0xFFFF3B30)]),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
                IconButton(
                  tooltip: tr('더 보기', 'More'),
                  onPressed: () {
                    _sizeTimer?.cancel();
                    setState(() => _paletteMore = !_paletteMore);
                  },
                  icon: Icon(Icons.more_horiz_rounded, color: look.panelInk),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = dark ? Colors.white.withValues(alpha: .05) : Colors.black.withValues(alpha: .05)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 32) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.dark != dark;
}

class _DashBox extends CustomPainter {
  _DashBox(this.color, [this.k = 1]);
  final Color color;

  /// 판 배율의 역수: 선 굵기와 점선 간격이 화면에서 늘 같게
  final double k;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * k;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(10 * k)));
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 10 * k) {
        canvas.drawPath(m.extractPath(d, d + 6 * k), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashBox old) => old.color != color || old.k != k;
}

class _RoundGlass extends StatelessWidget {
  const _RoundGlass({required this.icon, required this.label, required this.onTap});
  final LineIconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final look = TripLook.of(context);
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        // 떠 있는 단추: 리퀴드 글래스 구슬
        child: LiquidGlassContainer(
          radius: 22,
          dark: look.dark,
          tintOpacity: .3,
          pressDepth: .08,
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Center(child: LineIcon(icon, size: icon.vw == 18 ? 18 : 22, color: look.panelInk))),
        ),
      ),
    );
  }
}

/// 장소·시간·날씨 칩: 반투명 유리 알약. 색을 고르지 않으면 뒤 밝기에 맞춘 글자색.
class _Chip extends StatelessWidget {
  const _Chip({required this.item, required this.dark});
  final DecoItem item;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final fs = item.size / 6;
    final tint = item.color;
    final onDark = tint != null ? tint.computeLuminance() < .45 : dark;
    final fg = tint != null ? (onDark ? Colors.white : const Color(0xFF1D1D1F)) : (dark ? const Color(0xFFF2F4FF) : const Color(0xFF22222A));
    final icon = switch (item.chip) { ChipType.place => Icons.place_outlined, ChipType.time => Icons.schedule_rounded, ChipType.weather => null };
    return ClipRRect(
      borderRadius: BorderRadius.circular(fs),
      child: BackdropFilter(
        filter: glassFilter(12),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tint?.withValues(alpha: .72) ?? (dark ? Colors.black.withValues(alpha: .28) : Colors.white.withValues(alpha: .62)),
            borderRadius: BorderRadius.circular(fs),
            border: Border.all(color: Colors.white.withValues(alpha: .45), width: .6),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[Icon(icon, size: fs * .85, color: fg), SizedBox(width: fs * .25)],
            Text(item.text, style: TextStyle(fontSize: fs * .78, fontWeight: FontWeight.w500, color: fg)),
          ]),
        ),
      ),
    );
  }
}

/// 음악 위젯: 앨범 커버(없으면 회색 바탕에 음표), 곡명·아티스트(길면 천천히 흘러감), 재생 버튼
class _MusicWidget extends StatelessWidget {
  const _MusicWidget({required this.item});
  final DecoItem item;
  @override
  Widget build(BuildContext context) {
    final fs = item.size / 6;
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(fs * .5),
      child: AspectRatio(
        aspectRatio: 1,
        child: item.cover != null
            ? Image.network(item.cover!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _blank(fs))
            : _blank(fs),
      ),
    );
    final title = _Marquee(text: item.text, style: TextStyle(fontSize: fs * .9, fontWeight: FontWeight.w700, color: const Color(0xFF1D1D1F)));
    final artist = _Marquee(text: item.artist, style: TextStyle(fontSize: fs * .75, color: const Color(0xFF55555B)));
    final play = item.url.isEmpty
        ? null
        : Container(
            width: fs * 1.8,
            height: fs * 1.8,
            decoration: const BoxDecoration(color: Color(0xFF1D1D1F), shape: BoxShape.circle),
            child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: fs * 1.2),
          );
    // 유리 위젯: 반투명 흰 판 + 위가 더 밝은 빛 + 흰 머리카락 테두리.
    // (판 안에서 BackdropFilter를 쓰면 확대·회전된 판 위에서 내용까지 뿌옇게 덮여서 흐림 없이 유리 느낌만 낸다)
    Widget box({required double radius, required EdgeInsets padding, required Widget child}) => Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white.withValues(alpha: .86), Colors.white.withValues(alpha: .66)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: .9), width: math.max(.5, fs * .06)),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: fs, offset: Offset(0, fs * .4), spreadRadius: -fs * .3)],
          ),
          child: child,
        );
    switch (item.style) {
      case MusicStyle.cover:
        return box(
          radius: fs * .9,
          padding: EdgeInsets.all(fs * .5),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Center(child: cover)),
            SizedBox(height: fs * .4),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [title, artist])),
              if (play != null) Transform.scale(scale: .8, child: play),
            ]),
          ]),
        );
      case MusicStyle.compact:
        return box(
          radius: fs * 1.45,
          padding: EdgeInsets.all(fs * .35),
          child: Row(children: [
            ClipOval(child: SizedBox(width: fs * 2.2, height: fs * 2.2, child: cover)),
            SizedBox(width: fs * .5),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [title, artist])),
            if (play != null) Transform.scale(scale: .8, child: play),
          ]),
        );
      case MusicStyle.card:
        return box(
          radius: fs * .9,
          padding: EdgeInsets.all(fs * .5),
          child: Row(children: [
            cover,
            SizedBox(width: fs * .6),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [title, SizedBox(height: fs * .15), artist])),
            if (play != null) ...[SizedBox(width: fs * .4), play],
          ]),
        );
    }
  }

  Widget _blank(double fs) => ColoredBox(color: const Color(0xFFE2E2E6), child: Center(child: Icon(Icons.music_note_rounded, color: const Color(0xFF8A8A92), size: fs * 1.4)));
}

/// 넘치는 글자는 좌우로 천천히 오가며 보여준다
class _Marquee extends StatefulWidget {
  const _Marquee({required this.text, required this.style});
  final String text;
  final TextStyle style;
  @override
  State<_Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<_Marquee> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final tp = TextPainter(text: TextSpan(text: widget.text, style: widget.style), maxLines: 1, textDirection: TextDirection.ltr)..layout();
      final over = tp.width - box.maxWidth;
      final text = Text(widget.text, style: widget.style, maxLines: 1, softWrap: false);
      // 기기 애니메이션이 꺼져 있어도 흐른다(느린 내용 움직임이라 잘린 글자를 끝까지 읽게)
      if (over <= 0) {
        if (_c.isAnimating) _c.stop();
        return text;
      }
      if (!_c.isAnimating) _c.repeat(reverse: true);
      // 세로로 제한 없는 자리(Column 안)에서도 OverflowBox가 무한 높이가 되지 않게 글자 높이로 묶는다
      return SizedBox(
        height: tp.height,
        child: ClipRect(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.translate(offset: Offset(-over * Curves.easeInOut.transform(((_c.value - .15) / .7).clamp(0.0, 1.0)), 0), child: child),
          child: OverflowBox(alignment: Alignment.centerLeft, maxWidth: double.infinity, child: text),
        ),
        ),
      );
    });
  }
}

