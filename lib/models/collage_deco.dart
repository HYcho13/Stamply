import 'dart:convert';
import 'dart:ui';

import '../l10n/lang.dart';

/// 콜라주 사진 모양
enum PhotoShape { round, rect, circle, heart, star, pixel, torn, polaroid, tornFrame }

Map<PhotoShape, String> get photoShapeNames => {
  PhotoShape.round: tr('둥근 모서리', 'Rounded'),
  PhotoShape.rect: tr('각진', 'Square'),
  PhotoShape.circle: tr('원', 'Circle'),
  PhotoShape.heart: tr('하트', 'Heart'),
  PhotoShape.star: tr('별', 'Star'),
  PhotoShape.pixel: tr('픽셀 하트', 'Pixel heart'),
  PhotoShape.torn: tr('찢어진 종이', 'Torn paper'),
  PhotoShape.polaroid: tr('폴라로이드', 'Polaroid'),
  PhotoShape.tornFrame: tr('찢어진 프레임', 'Torn frame'),
};

/// 정사각형으로 보이는 모양(원, 하트, 별, 픽셀 하트)
bool isSquareShape(PhotoShape s) => s == PhotoShape.circle || s == PhotoShape.heart || s == PhotoShape.star || s == PhotoShape.pixel;

/// 엽서 사진 하나를 콜라주에서 옮긴 정도. 기본 배치에서 얼마나 움직였는지만 저장한다.
class PhotoEdit {
  PhotoEdit({this.dx = 0, this.dy = 0, this.rot = 0, this.scale = 1, this.shape = PhotoShape.round, this.crumple = false, this.z});
  double dx, dy, rot, scale; // rot은 도
  PhotoShape shape;
  bool crumple;
  int? z;

  Map<String, dynamic> toJson() => {'dx': dx, 'dy': dy, 'rot': rot, 'scale': scale, 'shape': shape.name, 'crumple': crumple, 'z': z};
  factory PhotoEdit.fromJson(Map<String, dynamic> j) => PhotoEdit(
        dx: (j['dx'] as num?)?.toDouble() ?? 0,
        dy: (j['dy'] as num?)?.toDouble() ?? 0,
        rot: (j['rot'] as num?)?.toDouble() ?? 0,
        scale: (j['scale'] as num?)?.toDouble() ?? 1,
        shape: PhotoShape.values.asNameMap()[j['shape']] ?? PhotoShape.round,
        crumple: j['crumple'] as bool? ?? false,
        z: j['z'] as int?,
      );
}

enum DecoKind { text, sticker, photo, chip, music }

enum ChipType { place, time, weather }

enum MusicStyle { card, compact, cover }

/// 콜라주 위에 더한 것: 글자, 스티커, 사진, 칩(장소·시간·날씨), 음악 위젯.
/// [size]는 종류마다 뜻이 다르다: 글자 크기(px), 스티커·사진 너비(px), 칩·위젯은 기준 크기(×1/6이 글자 크기).
class DecoItem {
  DecoItem({
    required this.kind,
    required this.x,
    required this.y,
    this.rot = 0,
    this.size = 28,
    this.z,
    this.text = '',
    this.color,
    this.src = '',
    this.aspect = 1,
    this.shape = PhotoShape.round,
    this.crumple = false,
    this.chip = ChipType.place,
    this.at,
    this.ox = 0,
    this.oy = 0,
    this.artist = '',
    this.cover,
    this.url = '',
    this.platform = '',
    this.style = MusicStyle.card,
    this.font = 'sans',
  });

  final DecoKind kind;
  double x, y, rot, size;
  int? z;

  /// 글자(text), 칩 글자(chip), 곡명(music)
  String text;
  Color? color;

  /// 스티커: 'tape:#RRGGBB', 'heart:#RRGGBB', 'star:#RRGGBB', 'pixel:#RRGGBB', 'emoji:⭐', 'file:media/…'
  /// 사진: 문서 폴더 상대 경로
  String src;
  double aspect;
  PhotoShape shape;
  bool crumple;

  ChipType chip;

  /// 칩이 붙은 사진 키(item.id:k)와 사진 가운데에서 떨어진 거리
  String? at;
  double ox, oy;

  String artist;
  String? cover;
  String url, platform;
  MusicStyle style;

  /// 글자 글꼴(text): [decoFonts]의 이름
  String font;

  Map<String, dynamic> toJson() => {
        'k': kind.name, 'x': x, 'y': y, 'r': rot, 'z': size, 'zi': z, 's': text, 'c': color?.toARGB32(), 'src': src, 'ar': aspect,
        'sh': shape.name, 'cr': crumple, 'ct': chip.name, 'at': at, 'ox': ox, 'oy': oy, 'a': artist, 'cv': cover, 'url': url, 'plat': platform, 'ms': style.name, 'f': font,
      };

  factory DecoItem.fromJson(Map<String, dynamic> j) => DecoItem(
        kind: DecoKind.values.asNameMap()[j['k']] ?? DecoKind.text,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        rot: (j['r'] as num?)?.toDouble() ?? 0,
        size: (j['z'] as num?)?.toDouble() ?? 28,
        z: j['zi'] as int?,
        text: j['s'] as String? ?? '',
        color: j['c'] == null ? null : Color(j['c'] as int),
        src: j['src'] as String? ?? '',
        aspect: (j['ar'] as num?)?.toDouble() ?? 1,
        shape: PhotoShape.values.asNameMap()[j['sh']] ?? PhotoShape.round,
        crumple: j['cr'] as bool? ?? false,
        chip: ChipType.values.asNameMap()[j['ct']] ?? ChipType.place,
        at: j['at'] as String?,
        ox: (j['ox'] as num?)?.toDouble() ?? 0,
        oy: (j['oy'] as num?)?.toDouble() ?? 0,
        artist: j['a'] as String? ?? '',
        cover: j['cv'] as String?,
        url: j['url'] as String? ?? '',
        platform: j['plat'] as String? ?? '',
        style: MusicStyle.values.asNameMap()[j['ms']] ?? MusicStyle.card,
        font: j['f'] as String? ?? 'sans',
      );
}

/// 글자 글꼴 이름과 화면 이름. 실제 모양은 콜라주 화면의 decoTextStyle에서 정한다.
Map<String, String> get decoFonts => {
  'sans': tr('기본', 'Basic'),
  'bold': tr('굵게', 'Bold'),
  'thin': tr('가늘게', 'Thin'),
  'serif': tr('명조', 'Serif'),
  'mono': tr('타자기', 'Typewriter'),
  'dotum': tr('돋움', 'Dotum'),
};

enum Brush { pen, marker, crayon, pencil, eraser }

Map<Brush, String> get brushNames => {Brush.pen: tr('펜', 'Pen'), Brush.marker: tr('형광펜', 'Highlighter'), Brush.crayon: tr('크레용', 'Crayon'), Brush.pencil: tr('색연필', 'Colored pencil'), Brush.eraser: tr('지우개', 'Eraser')};

/// 손글씨·그림 한 획. 점은 콜라주 판(640 폭) 좌표.
class Stroke {
  Stroke({required this.brush, required this.color, required this.width, List<Offset>? points}) : points = points ?? [];
  final Brush brush;
  final Color color;
  final double width;
  final List<Offset> points;

  Map<String, dynamic> toJson() => {
        'b': brush.name, 'c': color.toARGB32(), 'w': width,
        // 점은 소수 한 자리로 줄여 저장
        'p': [for (final p in points) ...[(p.dx * 10).round() / 10, (p.dy * 10).round() / 10]],
      };
  factory Stroke.fromJson(Map<String, dynamic> j) {
    final p = (j['p'] as List).cast<num>();
    return Stroke(
      brush: Brush.values.asNameMap()[j['b']] ?? Brush.pen,
      color: Color(j['c'] as int),
      width: (j['w'] as num).toDouble(),
      points: [for (var i = 0; i + 1 < p.length; i += 2) Offset(p[i].toDouble(), p[i + 1].toDouble())],
    );
  }
}

/// 여행 하나의 콜라주 꾸미기(Trip.deco에 JSON으로 저장)
class CollageDeco {
  CollageDeco({Map<String, PhotoEdit>? photos, List<DecoItem>? items, List<Stroke>? strokes, this.inkZ})
      : photos = photos ?? {},
        items = items ?? [],
        strokes = strokes ?? [];

  final Map<String, PhotoEdit> photos;
  final List<DecoItem> items;
  final List<Stroke> strokes;

  /// 그림 층의 순서(없으면 사진 위, 꾸미기 아래)
  int? inkZ;

  bool get isEmpty => photos.isEmpty && items.isEmpty && strokes.isEmpty;

  PhotoEdit photo(String key) => photos.putIfAbsent(key, PhotoEdit.new);

  String encode() => jsonEncode({
        'ph': {for (final e in photos.entries) e.key: e.value.toJson()},
        'items': [for (final i in items) i.toJson()],
        'strokes': [for (final s in strokes) s.toJson()],
        'iz': inkZ,
      });

  factory CollageDeco.decode(String? raw) {
    if (raw == null || raw.isEmpty) return CollageDeco();
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return CollageDeco(
        photos: {for (final e in (j['ph'] as Map? ?? {}).entries) e.key as String: PhotoEdit.fromJson(e.value as Map<String, dynamic>)},
        items: [for (final i in j['items'] as List? ?? const []) DecoItem.fromJson(i as Map<String, dynamic>)],
        strokes: [for (final s in j['strokes'] as List? ?? const []) Stroke.fromJson(s as Map<String, dynamic>)],
        inkZ: j['iz'] as int?,
      );
    } catch (_) {
      return CollageDeco();
    }
  }
}
