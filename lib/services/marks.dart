import 'dart:convert';

import 'package:flutter/services.dart';

/// 나라·도시 도장 그림 목록(assets/marks/manifest.json).
///
/// 도장 키는 나라면 'JP', 도시면 'JP-tokyo'. 도시 그림이 없으면 나라 그림, 그것도 없으면
/// 코드로 그린 기본 도장을 쓴다.
class MarkCatalog {
  MarkCatalog({required this.countries, required this.cities, this.postageVariants = const {}});

  final Map<String, MarkEntry> countries;
  final Map<String, MarkEntry> cities;

  /// 같은 곳의 다른 우표 그림(assets/marks/variants.json): 도장 키 → 두 번째, 세 번째 … 그림 파일.
  /// 같은 곳에 다시 가면 차례로 쓴다([postage]의 visit).
  final Map<String, List<String>> postageVariants;

  static const dir = 'assets/marks';

  static MarkCatalog? _instance;

  /// 불러오지 않았으면 null(테스트 등). 그때는 나라 도장만 쓴다.
  static MarkCatalog? get maybeInstance => _instance;
  static set instance(MarkCatalog? c) => _instance = c;

  static Future<MarkCatalog> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final raw = await b.loadString('$dir/manifest.json');
    Map<String, dynamic>? variants;
    try {
      variants = jsonDecode(await b.loadString('$dir/variants.json')) as Map<String, dynamic>;
    } catch (_) {}
    return _instance = MarkCatalog.fromJson(jsonDecode(raw) as Map<String, dynamic>, variants: variants);
  }

  /// [variants]는 variants.json 내용. 우표 그림('postage')이 있는 것만 쓴다.
  factory MarkCatalog.fromJson(Map<String, dynamic> j, {Map<String, dynamic>? variants}) {
    Map<String, MarkEntry> read(Object? m) => {
          for (final e in (m as Map<String, dynamic>? ?? const {}).entries) e.key: MarkEntry.fromJson(e.key, e.value as Map<String, dynamic>),
        };
    final pv = <String, List<String>>{};
    for (final e in (variants?['variants'] as Map<String, dynamic>? ?? const {}).entries) {
      final files = [
        for (final v in e.value as List? ?? const [])
          if (v is Map && v['postage'] is String) v['postage'] as String,
      ];
      if (files.isNotEmpty) pv[e.key] = files;
    }
    return MarkCatalog(countries: read(j['countries']), cities: read(j['cities']), postageVariants: pv);
  }

  /// 도장 키의 나라 코드('JP-tokyo' → 'JP')
  static String countryOf(String key) => key.split('-').first;

  /// 도장 키에 쓸 그림. 도시 그림이 없으면 나라 그림, 둘 다 없으면 null.
  MarkEntry? seal(String key) {
    final c = cities[key] ?? countries[key];
    if (c?.seal != null) return c;
    final n = countries[countryOf(key)];
    return n?.seal != null ? n : null;
  }

  /// 우표 그림을 가진 도장 키. 도시 그림이 없으면 나라 키, 둘 다 없으면 null.
  /// 같은 우표가 나오는 여행끼리 같은 곳으로 센다(재방문 우표).
  String? postageKey(String? key) {
    if (key == null || key.isEmpty) return null;
    if ((cities[key] ?? countries[key])?.postage != null) return key;
    final c = countryOf(key);
    return countries[c]?.postage != null ? c : null;
  }

  /// 우표 그림 경로. [key]는 도시('JP-tokyo') 또는 나라('JP'). 도시 그림이 없으면 나라 그림, 둘 다 없으면 null.
  /// [visit]은 같은 곳에 앞서 간 횟수(처음이면 0). 다른 그림이 있으면 두 번째 방문부터 차례로 쓰고,
  /// 다 쓰면 처음 그림부터 다시 돈다.
  String? postage(String? key, {int visit = 0}) {
    final k = postageKey(key);
    if (k == null) return null;
    final all = [(cities[k] ?? countries[k])!.postage!, ...?postageVariants[k]];
    return '$dir/postage/${all[visit % all.length]}';
  }

  /// 도장에 적을 이름(영문). 도시면 도시 이름, 아니면 나라 이름.
  String? nameOf(String key) => (cities[key] ?? countries[key])?.nameEn;

  /// [country] 안에서 [texts](장소 이름, 주소 등)에 별칭이 들어 있는 도시를 찾는다.
  /// 둘 이상 맞으면 더 긴 별칭이 맞은 도시. 라틴 문자 별칭은 단어 단위로만 맞춘다
  /// ('Cork'가 'Corkscrew'에 맞지 않게), 한글·한자 등은 그대로 포함 여부를 본다.
  String? cityFor(String? country, Iterable<String> texts) {
    if (country == null || country.isEmpty) return null;
    final cc = country.toUpperCase();
    final hay = [
      for (final t in texts)
        if (t.trim().isNotEmpty) _norm(t)
    ];
    if (hay.isEmpty) return null;
    String? best;
    var bestLen = 0;
    for (final e in cities.values) {
      if (e.country != cc) continue;
      for (final a in e.matchWords) {
        final w = _norm(a);
        if (w.length <= bestLen || w.isEmpty) continue;
        if (hay.any((h) => _contains(h, w))) {
          best = e.key;
          bestLen = w.length;
        }
      }
    }
    return best;
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s.,·]+'), ' ').trim();

  static final _latin = RegExp(r'[a-z0-9]');

  static bool _contains(String hay, String w) {
    var i = hay.indexOf(w);
    while (i >= 0) {
      final before = i == 0 ? '' : hay[i - 1];
      final end = i + w.length;
      final after = end >= hay.length ? '' : hay[end];
      final edgeOk = !(_latin.hasMatch(w[0]) && _latin.hasMatch(before)) && !(_latin.hasMatch(w[w.length - 1]) && _latin.hasMatch(after));
      if (edgeOk) return true;
      i = hay.indexOf(w, i + 1);
    }
    return false;
  }
}

/// 매니페스트의 나라 또는 도시 하나
class MarkEntry {
  MarkEntry({required this.key, required this.country, this.nameEn, this.nameKo, this.nameLocal, this.aliases = const [], this.seal, this.postage});

  final String key;
  final String country;
  final String? nameEn, nameKo, nameLocal;
  final List<String> aliases;
  final SealArt? seal;

  /// 우표 그림 파일 이름(assets/marks/postage). 흰 톱니 테두리까지 그려진 투명 WebP.
  final String? postage;

  List<String> get matchWords => [
        ...aliases,
        for (final n in [nameEn, nameKo, nameLocal])
          if (n != null) n
      ];

  factory MarkEntry.fromJson(String key, Map<String, dynamic> j) {
    final name = j['name'] as Map<String, dynamic>? ?? const {};
    final s = j['seal'];
    return MarkEntry(
      key: key,
      country: ((j['country'] as String?) ?? MarkCatalog.countryOf(key)).toUpperCase(),
      nameEn: name['en'] as String?,
      nameKo: name['ko'] as String?,
      nameLocal: name['local'] as String?,
      aliases: [for (final a in j['aliases'] as List? ?? const []) a as String],
      seal: s is Map<String, dynamic> ? SealArt.fromJson(s) : null,
      postage: j['postage'] as String?,
    );
  }
}

/// 도장 그림 파일과 글자 칸. 칸은 정사각 캔버스를 0~1로 본 [x, y, 너비, 높이].
class SealArt {
  SealArt({required this.file, required this.date, this.nameBox, this.bbox = const Rect.fromLTWH(0, 0, 1, 1)});
  final String file;
  final Rect date;
  final Rect? nameBox;

  /// 잉크가 있는 부분(투명 여백 제외). 없으면 캔버스 전체.
  final Rect bbox;

  String get asset => '${MarkCatalog.dir}/seal/$file';

  static Rect _rect(Object? v) {
    final l = [for (final n in v as List) (n as num).toDouble()];
    return Rect.fromLTWH(l[0], l[1], l[2], l[3]);
  }

  factory SealArt.fromJson(Map<String, dynamic> j) {
    final name = j['name'];
    return SealArt(
      file: j['file'] as String,
      date: _rect(j['date']),
      nameBox: name is Map && name['box'] != null ? _rect(name['box']) : null,
      bbox: j['bbox'] == null ? const Rect.fromLTWH(0, 0, 1, 1) : _rect(j['bbox']),
    );
  }
}
