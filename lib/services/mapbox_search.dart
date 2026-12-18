import 'dart:convert';
import 'dart:math';

import '../models/models.dart';
import 'places.dart';

/// Mapbox 공개 토큰(lib/services/mapbox.dart와 같은 값, 지도 SDK 없이 테스트할 수 있게 따로 읽는다)
const _mapboxToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

/// Google Places 키가 있으면 Google, 없으면 Mapbox로 장소를 찾는다
PlaceSearch defaultPlaceSearch() => placesApiKey.isNotEmpty ? PlacesClient() : MapboxSearch();

/// Mapbox Search Box API: suggest(자동완성) → retrieve(좌표·나라).
/// Google처럼 한 세션 토큰으로 묶어야 요금이 세션 단위로 계산된다. 고르면 토큰을 새로 만든다.
class MapboxSearch implements PlaceSearch {
  MapboxSearch({String token = _mapboxToken, PlacesTransport? transport, this.language = 'ko', Random? random})
      : _token = token,
        _send = transport ?? httpTransport,
        _random = random ?? Random.secure();

  final String _token;
  final PlacesTransport _send;
  final Random _random;
  final String language;
  String? _session;

  String get sessionToken => _session ??= uuid4(_random);

  @override
  bool get enabled => _token.isNotEmpty;

  @override
  String get attribution => '© Mapbox';

  @override
  Future<List<PlaceSuggestion>> autocomplete(String input, {Place? near}) async {
    final q = input.trim();
    if (!enabled || q.isEmpty) return const [];
    final url = Uri.https('api.mapbox.com', '/search/searchbox/v1/suggest', {
      'q': q,
      'language': language,
      'limit': '6',
      'session_token': sessionToken,
      // 여행지 근처를 먼저. Search Box API는 proximity=none을 400으로 거절하므로, 모르면 칸을 빼서 기본값에 맡긴다
      if (near != null) 'proximity': '${near.lng.toStringAsFixed(5)},${near.lat.toStringAsFixed(5)}',
      'access_token': _token,
    });
    final res = await _send('GET', url, const {}, null);
    _check(res);
    return parseSuggest(jsonDecode(res.body) as Map<String, dynamic>);
  }

  @override
  Future<Place> details(String placeId) async {
    if (!enabled) throw const PlacesException(0, '토큰이 없어요');
    final url = Uri.https('api.mapbox.com', '/search/searchbox/v1/retrieve/$placeId', {
      'language': language,
      'session_token': sessionToken,
      'access_token': _token,
    });
    try {
      final res = await _send('GET', url, const {}, null);
      _check(res);
      final p = parseRetrieve(jsonDecode(res.body) as Map<String, dynamic>, placeId);
      if (p == null) throw const PlacesException(404, '장소를 찾지 못했어요');
      return p;
    } finally {
      _session = null;
    }
  }

  @override
  void endSession() => _session = null;

  static void _check(({int status, String body}) res) {
    if (res.status >= 200 && res.status < 300) return;
    String msg = res.body;
    try {
      msg = (jsonDecode(res.body) as Map)['message'] as String? ?? msg;
    } catch (_) {}
    throw PlacesException(res.status, msg);
  }

  /// 후보: 분류(카페, 음식점 같은 카테고리)와 브랜드는 좌표가 없어 뺀다
  static List<PlaceSuggestion> parseSuggest(Map<String, dynamic> j) => [
        for (final s in (j['suggestions'] as List? ?? const []))
          if (s is Map && s['mapbox_id'] is String && !const {'category', 'brand'}.contains(s['feature_type']))
            PlaceSuggestion(
              placeId: s['mapbox_id'] as String,
              mainText: (s['name'] as String?) ?? '',
              secondaryText: (s['place_formatted'] as String?) ?? (s['full_address'] as String?) ?? '',
            ),
      ];

  static Place? parseRetrieve(Map<String, dynamic> j, String id) {
    final fs = j['features'] as List? ?? const [];
    if (fs.isEmpty) return null;
    final f = fs.first as Map;
    final c = ((f['geometry'] as Map?)?['coordinates'] as List?) ?? const [];
    if (c.length < 2) return null;
    final p = (f['properties'] as Map?) ?? const {};
    final ctx = (p['context'] as Map?) ?? const {};
    final coords = p['coordinates'] as Map?;
    return Place(
      name: (p['name'] as String?) ?? '',
      // Google 장소 id와 섞이지 않게 앞에 표시를 붙인다(구글 지도 앱 링크는 이 id를 쓰지 않는다)
      placeId: 'mapbox:${(p['mapbox_id'] as String?) ?? id}',
      lat: ((coords?['latitude'] as num?) ?? c[1] as num).toDouble(),
      lng: ((coords?['longitude'] as num?) ?? c[0] as num).toDouble(),
      countryCode: ((ctx['country'] as Map?)?['country_code'] as String?)?.toUpperCase(),
      address: (p['full_address'] as String?) ?? (p['place_formatted'] as String?) ?? '',
    );
  }
}
