import 'dart:math' as math;
import 'dart:ui';

/// 엽서 앞면 캔버스의 가로:세로(우편엽서 148×100mm에 가깝게)
const postcardAspect = 3 / 2;

/// 엽서 앞면의 레이어 하나. 목록 순서가 쌓이는 순서(뒤 → 앞)다.
///
/// 위치·크기는 캔버스 크기에 대한 비율이라 어느 화면 크기에서 그려도 같은 모습이다.
/// [x], [y]는 레이어 중심(캔버스 가로·세로 대비 0~1), [rotation]은 라디안, [scale]은 기본 크기의 배율.
sealed class PostcardLayer {
  PostcardLayer({required this.id, this.x = .5, this.y = .5, this.scale = 1, this.rotation = 0});
  final String id;
  double x, y, scale, rotation;

  /// 손가락으로 움직이고 돌릴 수 있는지(펜 획은 그린 자리에 고정)
  bool get movable => true;

  Map<String, dynamic> toJson();

  Map<String, dynamic> _base(String type) => {'type': type, 'id': id, 'x': _r(x), 'y': _r(y), 'scale': _r(scale), 'rot': _r(rotation)};

  static PostcardLayer fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String;
    final x = _d(j['x'], .5), y = _d(j['y'], .5), s = _d(j['scale'], 1), r = _d(j['rot'], 0);
    return switch (j['type']) {
      'media' => MediaLayer(id: id, path: j['path'] as String, x: x, y: y, scale: s, rotation: r),
      'text' => TextLayer(id: id, text: j['text'] as String, color: Color(j['color'] as int), x: x, y: y, scale: s, rotation: r),
      'sticker' => StickerLayer(id: id, sticker: j['sticker'] as String, x: x, y: y, scale: s, rotation: r),
      'stroke' => StrokeLayer(id: id, color: Color(j['color'] as int), width: _d(j['width'], .01), points: _points(j['points'] as List)),
      final t => throw FormatException('모르는 레이어 종류: $t'),
    };
  }

  static List<PostcardLayer> listFromJson(List<dynamic> list) => <PostcardLayer>[for (final e in list) fromJson(e as Map<String, dynamic>)];
  static List<Map<String, dynamic>> listToJson(List<PostcardLayer> layers) => [for (final l in layers) l.toJson()];
}

/// 엽서에 놓은 사진·영상. [path]로 [Postcard.media]의 원본을 가리킨다.
class MediaLayer extends PostcardLayer {
  MediaLayer({required super.id, required this.path, super.x, super.y, super.scale, super.rotation});
  final String path;

  /// scale 1일 때 캔버스 가로 대비 너비
  static const baseWidth = .46;

  @override
  Map<String, dynamic> toJson() => {..._base('media'), 'path': path};
}

/// 글자. 크기는 scale로 키운다.
class TextLayer extends PostcardLayer {
  TextLayer({required super.id, required this.text, required this.color, super.x, super.y, super.scale, super.rotation});
  String text;
  Color color;

  /// scale 1일 때 캔버스 가로 대비 글자 크기
  static const baseFontSize = .06;

  @override
  Map<String, dynamic> toJson() => {..._base('text'), 'text': text, 'color': color.toARGB32()};
}

/// 테이프·스티커. [sticker]는 lib/widgets/stickers.dart의 이름.
class StickerLayer extends PostcardLayer {
  StickerLayer({required super.id, required this.sticker, super.x, super.y, super.scale, super.rotation});
  final String sticker;

  /// scale 1일 때 캔버스 가로 대비 너비
  static const baseWidth = .2;

  @override
  Map<String, dynamic> toJson() => {..._base('sticker'), 'sticker': sticker};
}

/// 손글씨·그림 한 획. 점은 캔버스 대비 비율(0~1), 굵기는 캔버스 가로 대비 비율.
class StrokeLayer extends PostcardLayer {
  StrokeLayer({required super.id, required this.color, required this.width, List<Offset>? points}) : points = points ?? [];
  final Color color;
  final double width;
  final List<Offset> points;

  @override
  bool get movable => false;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'stroke',
        'id': id,
        'color': color.toARGB32(),
        'width': _r(width),
        // [x0, y0, x1, y1, ...] 소수 넷째 자리까지(긴 손글씨도 JSON이 너무 커지지 않게)
        'points': [for (final p in points) ...[_r(p.dx), _r(p.dy)]],
      };
}

double _r(double v) => (v * 10000).roundToDouble() / 10000;
double _d(Object? v, double fallback) => (v as num?)?.toDouble() ?? fallback;
List<Offset> _points(List<dynamic> flat) => [for (var i = 0; i + 1 < flat.length; i += 2) Offset((flat[i] as num).toDouble(), (flat[i + 1] as num).toDouble())];

/// 레이어가 없는 예전 엽서(사진만 있는 엽서)를 처음 열 때 쓸 기본 배치.
/// 사진을 캔버스에 고르게 흩어 살짝씩 기울여 놓는다. 같은 엽서는 늘 같은 배치가 나온다.
List<MediaLayer> scatterMedia(List<String> paths, {required String seed}) {
  final n = paths.length;
  if (n == 0) return [];
  final rand = math.Random(seed.hashCode);
  final cols = n <= 1 ? 1 : (n <= 4 ? 2 : 3);
  final rows = (n / cols).ceil();
  final scale = n == 1 ? 1.5 : (n <= 2 ? 1.0 : (n <= 4 ? .8 : .6));
  return [
    for (var i = 0; i < n; i++)
      MediaLayer(
        id: 'm$i',
        path: paths[i],
        x: (i % cols + .5) / cols + (rand.nextDouble() - .5) * .06,
        y: (i ~/ cols + .5) / rows + (rand.nextDouble() - .5) * .06,
        scale: scale,
        rotation: n == 1 ? 0 : (rand.nextDouble() - .5) * .18,
      ),
  ];
}
