import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

import 'postcard_layers.dart';

import '../l10n/lang.dart';

export 'postcard_layers.dart';

final _rand = Random();

/// 기기에서 만든 레코드의 id. 시각 + 난수라 여러 기기에서 만들어도 겹치지 않는다(동기화 대비).
String newId([String prefix = '']) =>
    '$prefix${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 32).toRadixString(36).padLeft(7, '0')}';

/// 여행 목적지 하나: 나라(ISO 3166-1 alpha-2)와 고른 도시(도시 목록 키, 예: 'IT-milan'). 도시는 없을 수 있다.
class Destination {
  const Destination(this.country, [this.city]);
  final String country;
  final String? city;

  Map<String, dynamic> toJson() => {'country': country, if (city != null) 'city': city};
  static Destination? fromJson(Object? j) {
    if (j is! Map) return null;
    final c = j['country'];
    if (c is! String || c.isEmpty) return null;
    final city = j['city'];
    return Destination(c.toUpperCase(), city is String && city.isNotEmpty ? city : null);
  }

  /// 저장용 JSON 목록. 비어 있으면 null.
  static String? encodeList(List<Destination> l) => l.isEmpty ? null : jsonEncode([for (final d in l) d.toJson()]);

  /// 저장된 JSON 목록을 읽는다. 없거나 깨졌으면 예전 칸([country]·[city])으로 하나를 만든다.
  /// 같은 나라·도시가 두 번 들어 있으면 하나만 남긴다.
  static List<Destination> decodeList(String? raw, {String? country, String? city}) {
    final out = <Destination>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final l = jsonDecode(raw);
        if (l is List) {
          for (final e in l) {
            final d = fromJson(e);
            if (d != null && !out.contains(d)) out.add(d);
          }
        }
      } on FormatException {
        // 깨진 값이면 예전 칸으로
      }
    }
    if (out.isEmpty && country != null && country.isNotEmpty) out.add(Destination(country.toUpperCase(), city));
    return out;
  }

  @override
  bool operator ==(Object other) => other is Destination && other.country == country && other.city == city;
  @override
  int get hashCode => Object.hash(country, city);
  @override
  String toString() => city == null ? country : '$country/$city';
}

/// 여행 하나. [startDay]·[endDay]는 'yyyy-MM-dd'이고, 계획만 있는 여행은 비어 있을 수 있다.
class Trip {
  /// [destinations]를 주지 않으면 [country]·[city]로 목적지 하나를 만든다.
  Trip({required this.id, required this.title, this.startDay, this.endDay, this.sortOrder = 0, List<Destination>? destinations, String? country, String? city, this.stampPath, this.deco, this.ownerId})
      : destinations = destinations ?? [if (country != null && country.isNotEmpty) Destination(country, city)];
  final String id;
  String title;
  String? startDay;
  String? endDay;
  int sortOrder;

  /// 여행 목적지(나라·도시) 목록. 한 여정에서 여러 나라를 갈 수 있다. 첫 목적지가 대표다.
  List<Destination> destinations;

  /// 대표 나라(첫 목적지). 폴더 국기, 기본 우표에 쓴다.
  String? get country => destinations.isEmpty ? null : destinations.first.country;

  /// 대표 도시(첫 목적지의 도시). 도시 목록의 키('JP-tokyo')이고, 고르지 않았으면 null.
  String? get city => destinations.isEmpty ? null : destinations.first.city;

  /// 여행의 모든 나라(겹치지 않게, 고른 순서)
  List<String> get countries => {for (final d in destinations) d.country}.toList();

  /// 폴더에 클립으로 걸리는 우표 사진(문서 폴더 상대 경로). 없으면 나라 기본 우표.
  String? stampPath;

  /// 콜라주 꾸미기 JSON(CollageDeco). 없으면 꾸미지 않은 콜라주.
  String? deco;

  /// 계정에 올린 여행이면 주인 계정 id(함께 쓰는 여행은 친구 계정일 수 있다). 기기에만 있으면 null.
  String? ownerId;
}

enum MediaKind { image, video }

/// 사진 또는 영상 한 개. [isAsset]이면 앱에 포함된 예시 파일, 아니면 기기 파일 경로.
class MediaItem {
  MediaItem({required this.path, required this.kind, required this.aspect, this.isAsset = false});
  final String path;
  final MediaKind kind;
  final double aspect; // 가로 / 세로
  final bool isAsset;

  bool get isVideo => kind == MediaKind.video;

  Map<String, dynamic> toJson() => {'path': path, 'kind': kind.name, 'aspect': aspect, 'isAsset': isAsset};
  factory MediaItem.fromJson(Map<String, dynamic> j) => MediaItem(
        path: j['path'] as String,
        kind: MediaKind.values.byName(j['kind'] as String),
        aspect: (j['aspect'] as num).toDouble(),
        isAsset: j['isAsset'] as bool? ?? false,
      );
}

/// 일정에 딸린 엽서.
///
/// [media]는 원본 사진·영상 목록(콜라주·엽서 묶음이 쓴다), [layers]는 앞면 캔버스에 놓인 모습이다.
/// [layers]가 null이면 아직 엽서 편집기에서 열어 본 적 없는 엽서(사진만 있는 예전 엽서)다.
class Postcard {
  Postcard({List<MediaItem>? media, this.memo = '', this.layers}) : media = media ?? [];
  final List<MediaItem> media;
  String memo; // 뒷면 메모
  List<PostcardLayer>? layers;

  bool get isEmpty => media.isEmpty && (layers?.isEmpty ?? true) && memo.isEmpty;

  /// 편집기에서 쓸 레이어. 없으면 사진을 흩어 놓은 기본 배치를 만든다.
  /// (`List<MediaLayer>`를 그대로 넣으면 나중에 글자·스티커를 더할 때 타입 오류가 나므로 새 목록에 담는다)
  List<PostcardLayer> ensureLayers(String seed) => layers ??= <PostcardLayer>[...scatterMedia([for (final m in media) m.path], seed: seed)];

  /// 레이어에서 빠진 사진·영상은 원본 목록에서도 뺀다. 빠진 원본을 돌려준다(파일 정리용).
  List<MediaItem> pruneMedia() {
    final l = layers;
    if (l == null) return [];
    final used = {for (final x in l) if (x is MediaLayer) x.path};
    final removed = media.where((m) => !used.contains(m.path)).toList();
    media.removeWhere((m) => !used.contains(m.path));
    return removed;
  }

  MediaItem? mediaOf(String path) => media.where((m) => m.path == path).firstOrNull;

  Map<String, dynamic> toJson() => {
        'media': media.map((m) => m.toJson()).toList(),
        'memo': memo,
        if (layers != null) 'layers': PostcardLayer.listToJson(layers!),
      };
  factory Postcard.fromJson(Map<String, dynamic> j) => Postcard(
        media: (j['media'] as List).map((e) => MediaItem.fromJson(e as Map<String, dynamic>)).toList(),
        memo: j['memo'] as String? ?? '',
        layers: j['layers'] == null ? null : PostcardLayer.listFromJson(j['layers'] as List),
      );
}

/// 장소 검색(Google Places)에서 고른 장소. [countryCode]는 ISO 3166-1 alpha-2(예: 'JP').
class Place {
  const Place({required this.name, required this.placeId, required this.lat, required this.lng, this.countryCode, this.address = ''});
  final String name;
  final String placeId;
  final double lat, lng;
  final String? countryCode;
  final String address;

  Map<String, dynamic> toJson() => {'name': name, 'placeId': placeId, 'lat': lat, 'lng': lng, 'countryCode': countryCode, 'address': address};
  factory Place.fromJson(Map<String, dynamic> j) => Place(
        name: j['name'] as String,
        placeId: j['placeId'] as String,
        lat: (j['lat'] as num).toDouble(),
        lng: (j['lng'] as num).toDouble(),
        countryCode: j['countryCode'] as String?,
        address: j['address'] as String? ?? '',
      );

  @override
  bool operator ==(Object other) => other is Place && other.placeId == placeId && other.name == name && other.lat == lat && other.lng == lng && other.countryCode == countryCode;
  @override
  int get hashCode => Object.hash(placeId, name, lat, lng, countryCode);
}

/// 일정 하나. [day]는 'yyyy-MM-dd', [time]은 'HH:mm' 또는 빈 문자열.
/// [place]는 화면에 보이는 장소 이름(직접 적어도 된다), [placeInfo]는 검색해서 고른 경우에만 있다.
class TripItem {
  TripItem({
    required this.id,
    required this.tripId,
    required this.day,
    this.time = '',
    required this.text,
    this.place = '',
    this.placeInfo,
    this.memo = '',
    this.done = false,
    this.card,
    this.order = 0,
  });
  final String id;
  final String tripId;
  String day;
  String time;
  String text;
  String place;
  Place? placeInfo;
  String memo; // 편집 창에서만 보이는 메모
  bool done;
  Postcard? card;
  int order; // 같은 시간대 안에서의 입력 순서

  bool get hasCard => card != null && card!.media.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id, 'tripId': tripId, 'day': day, 'time': time, 'text': text, 'place': place, 'placeInfo': placeInfo?.toJson(), 'memo': memo,
        'done': done, 'order': order, 'card': card?.toJson(),
      };
  factory TripItem.fromJson(Map<String, dynamic> j, {String? tripId}) => TripItem(
        id: j['id'] as String,
        tripId: tripId ?? j['tripId'] as String? ?? '',
        day: j['day'] as String,
        time: j['time'] as String? ?? '',
        text: j['text'] as String,
        place: j['place'] as String? ?? '',
        placeInfo: j['placeInfo'] == null ? null : Place.fromJson(j['placeInfo'] as Map<String, dynamic>),
        memo: j['memo'] as String? ?? '',
        done: j['done'] as bool? ?? false,
        order: j['order'] as int? ?? 0,
        card: j['card'] == null ? null : Postcard.fromJson(j['card'] as Map<String, dynamic>),
      );
}

/// 탭 배경 종류. cards는 그 여행의 엽서 사진을 배경으로, preset은 [BgPreset].
enum BgMode { none, color, image, cards, preset }

/// 프리셋 배경: 격자, 종이 질감, 칠판, 엽서 대표색 자동 추출
enum BgPreset { grid, paper, board, auto }

Map<BgPreset, String> get bgPresetNames => {BgPreset.grid: tr('격자', 'Grid'), BgPreset.paper: tr('종이 질감', 'Paper'), BgPreset.board: tr('칠판', 'Chalkboard'), BgPreset.auto: tr('자동 추출', 'From photos')};

/// 여행의 탭 하나(스케줄·콜라주·엽서)를 꾸미는 설정.
class TabTheme {
  TabTheme({
    this.accent,
    this.mode = BgMode.none,
    this.color = const Color(0xFFF2F2F5),
    this.imagePath,
    this.blur = 0,
    this.imageDark = false,
    this.gradient = false,
    this.color2,
    this.angle = 160,
    this.radial = false,
    List<Color>? moreColors,
    this.preset = BgPreset.grid,
  }) : moreColors = moreColors ?? [];
  Color? accent;
  BgMode mode;
  Color color;
  String? imagePath;
  double blur;
  bool imageDark;

  /// 색상 배경을 두 색 그라데이션으로
  bool gradient;
  Color? color2;

  /// 그라데이션 각도(도, CSS linear-gradient와 같은 기준: 0이 위쪽, 시계 방향)
  double angle;

  /// 가운데에서 바깥으로 퍼지는 원형 그라데이션(각도는 쓰지 않음)
  bool radial;

  /// 세 번째 이후 그라데이션 색(최대 [maxGradientColors]까지)
  List<Color> moreColors;
  BgPreset preset;

  static const maxGradientColors = 4;

  bool get hasGradient => mode == BgMode.color && gradient && color2 != null;

  /// 그라데이션에 쓰는 색 전체(첫 색, 두 번째 색, 그 뒤 색)
  List<Color> get gradientColors => [color, if (color2 != null) color2!, ...moreColors];

  Color get accentOrDefault => accent ?? const Color(0xFF1D1D1F);
  Color get onAccent => accentOrDefault.computeLuminance() > .45 ? const Color(0xFF1D1D1F) : Colors.white;

  /// 배경 위 글자를 밝게 바꿔야 하는지
  bool get isDark => switch (mode) {
        BgMode.color => hasGradient ? gradientToneOf(gradientColors, angle, radial: radial) : color.computeLuminance() < .36,
        BgMode.image => imagePath != null && imageDark,
        BgMode.cards => true,
        BgMode.preset => preset == BgPreset.board,
        BgMode.none => false,
      };

  /// 그라데이션 배경의 밝기: 위쪽(제목·탭이 놓이는 곳)에 무게를 둔다
  static bool gradientTone(Color a, Color b, double angle) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    final r = angle * pi / 180;
    final l = sin(r).abs() + 2 * cos(r).abs();
    final k = (.5 + cos(r) / l).clamp(0.0, 1.0);
    final top = la * (1 - k) + lb * k;
    return (.6 * top + .4 * (la + lb) / 2) < .36;
  }

  /// 여러 색 그라데이션의 밝기. 원형은 화면 위쪽이 바깥 색에 가깝다.
  static bool gradientToneOf(List<Color> colors, double angle, {bool radial = false}) {
    if (colors.length == 2 && !radial) return gradientTone(colors[0], colors[1], angle);
    final ls = [for (final c in colors) c.computeLuminance()];
    double at(double t) {
      final x = t.clamp(0.0, 1.0) * (ls.length - 1);
      final i = x.floor().clamp(0, ls.length - 2);
      return ls[i] + (ls[i + 1] - ls[i]) * (x - i);
    }

    final double top;
    if (radial) {
      top = at(.85);
    } else {
      final r = angle * pi / 180;
      final l = sin(r).abs() + 2 * cos(r).abs();
      top = at(.5 + cos(r) / l);
    }
    final mean = ls.reduce((a, b) => a + b) / ls.length;
    return (.6 * top + .4 * mean) < .36;
  }

  /// 그라데이션 시작·끝 정렬(CSS 각도 → Alignment)
  (Alignment, Alignment) get gradientEnds {
    final r = angle * pi / 180;
    final dx = sin(r), dy = -cos(r);
    return (Alignment(-dx, -dy), Alignment(dx, dy));
  }

  TabTheme copy() => TabTheme.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'accent': accent?.toARGB32(), 'mode': mode.name, 'color': color.toARGB32(),
        'imagePath': imagePath, 'blur': blur, 'imageDark': imageDark,
        'gradient': gradient, 'color2': color2?.toARGB32(), 'angle': angle, 'preset': preset.name,
        'radial': radial, 'moreColors': [for (final c in moreColors) c.toARGB32()],
      };

  /// DB의 extra 칸에 들어가는 부분(그라데이션, 프리셋)
  Map<String, dynamic> extraJson() => {
        'gradient': gradient, 'color2': color2?.toARGB32(), 'angle': angle, 'preset': preset.name,
        'radial': radial, 'moreColors': [for (final c in moreColors) c.toARGB32()],
      };
  void applyExtra(Map<String, dynamic> j) {
    gradient = j['gradient'] as bool? ?? false;
    color2 = j['color2'] == null ? null : Color(j['color2'] as int);
    angle = (j['angle'] as num?)?.toDouble() ?? 160;
    preset = BgPreset.values.asNameMap()[j['preset']] ?? BgPreset.grid;
    radial = j['radial'] as bool? ?? false;
    moreColors = [for (final v in (j['moreColors'] as List?) ?? const []) Color(v as int)];
  }

  factory TabTheme.fromJson(Map<String, dynamic> j) => TabTheme(
        accent: j['accent'] == null ? null : Color(j['accent'] as int),
        mode: BgMode.values.asNameMap()[j['mode']] ?? BgMode.none,
        color: Color(j['color'] as int? ?? 0xFFF2F2F5),
        imagePath: j['imagePath'] as String?,
        blur: (j['blur'] as num?)?.toDouble() ?? 0,
        imageDark: j['imageDark'] as bool? ?? false,
      )..applyExtra(j);
}

const accentPalette = <Color>[
  Color(0xFF1D1D1F), Color(0xFF8E8E93), Color(0xFFFF3B30), Color(0xFFFF9500),
  Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF00C7BE), Color(0xFF30B0C7),
  Color(0xFF007AFF), Color(0xFF5856D6), Color(0xFFAF52DE), Color(0xFFFF2D55),
  Color(0xFFA2845E), Color(0xFFD9622B), Color(0xFF6B8F71), Color(0xFFC08A8A),
];

const backgroundPalette = <Color>[
  Color(0xFFF2F2F5), Color(0xFFFBFAF7), Color(0xFFF6F1E9), Color(0xFFEEE6D8),
  Color(0xFFE8EEF2), Color(0xFFE5EFE8), Color(0xFFF3E8EE), Color(0xFFEDE9F6),
  Color(0xFFFFF4D6), Color(0xFFDCE7F5), Color(0xFFD9D6CF), Color(0xFF2C2C2E),
  Color(0xFF1C1C1E), Color(0xFF24324A), Color(0xFF2F3B2F), Color(0xFF3A2E2A),
];
