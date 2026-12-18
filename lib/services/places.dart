import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../models/models.dart';

/// Places API(New) 키. 코드에 넣지 않고 실행할 때 넣는다:
///   flutter run --dart-define-from-file=config/keys.json
/// PLACES_API_KEY가 없으면 MAPS_API_KEY를 같이 쓴다.
const _placesKey = String.fromEnvironment('PLACES_API_KEY');
const _mapsKey = String.fromEnvironment('MAPS_API_KEY');
const placesApiKey = _placesKey == '' ? _mapsKey : _placesKey;

/// 자동완성 후보 하나
class PlaceSuggestion {
  const PlaceSuggestion({required this.placeId, required this.mainText, this.secondaryText = ''});
  final String placeId;
  final String mainText; // 장소 이름
  final String secondaryText; // 주소·지역
}

/// HTTP 한 번. 테스트에서는 가짜로 바꾼다.
typedef PlacesTransport = Future<({int status, String body})> Function(String method, Uri url, Map<String, String> headers, String? body);

/// 장소 검색 칸이 쓰는 검색: 자동완성 후보 → 고르면 상세(이름·좌표·국가 코드).
/// Google Places 키가 있으면 Google, 없으면 Mapbox Search Box(지도 토큰)를 쓴다.
abstract class PlaceSearch {
  bool get enabled;
  /// [near]가 있으면 그 근처 결과를 먼저(없으면 서비스 기본: 보통 접속한 곳 근처)
  Future<List<PlaceSuggestion>> autocomplete(String input, {Place? near});
  Future<Place> details(String placeId);
  void endSession();

  /// 후보 목록 아래에 적는 출처 표기(각 서비스 약관)
  String get attribution;
}

/// Google Places API(New)를 HTTP로 부른다.
///
/// 자동완성과 상세 조회는 한 "세션"으로 묶어야 자동완성 요금이 따로 붙지 않는다.
/// 같은 세션 토큰으로 자동완성을 여러 번 부르고, 장소를 고르면 그 토큰으로 상세 조회를 한 번 한 뒤 토큰을 새로 만든다.
class PlacesClient implements PlaceSearch {
  PlacesClient({String apiKey = placesApiKey, PlacesTransport? transport, this.languageCode = 'ko', Random? random})
      : _apiKey = apiKey,
        _send = transport ?? httpTransport,
        _random = random ?? Random.secure();

  final String _apiKey;
  final PlacesTransport _send;
  final Random _random;
  final String languageCode;

  /// 키가 없으면 검색을 하지 않는다(장소는 직접 적기만 된다)
  @override
  bool get enabled => _apiKey.isNotEmpty;

  @override
  String get attribution => 'Powered by Google';

  // 'places:autocomplete'를 상대 경로로 resolve하면 'places:'가 URI 스킴으로 읽히므로 전체 주소를 쓴다
  static final _autocompleteUrl = Uri.parse('https://places.googleapis.com/v1/places:autocomplete');
  static final _nearbyUrl = Uri.parse('https://places.googleapis.com/v1/places:searchNearby');
  static Uri _detailsUrl(String placeId, Map<String, String> query) => Uri.https('places.googleapis.com', '/v1/places/$placeId', query);

  String? _session;

  /// 지금 세션 토큰(UUID v4). 처음 쓸 때 만든다.
  String get sessionToken => _session ??= _uuid4();

  /// 자동완성. 같은 세션 토큰을 이어 쓴다.
  @override
  Future<List<PlaceSuggestion>> autocomplete(String input, {Place? near}) async {
    final q = input.trim();
    if (!enabled || q.isEmpty) return const [];
    final res = await _send(
      'POST',
      _autocompleteUrl,
      _headers(fieldMask: 'suggestions.placePrediction.placeId,suggestions.placePrediction.structuredFormat'),
      jsonEncode({
        'input': q,
        'sessionToken': sessionToken,
        'languageCode': languageCode,
        if (near != null)
          'locationBias': {
            'circle': {
              'center': {'latitude': near.lat, 'longitude': near.lng},
              'radius': 50000.0,
            },
          },
      }),
    );
    _check(res);
    return parseAutocomplete(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// 고른 장소의 이름, 좌표, 국가 코드. 세션을 끝내고 다음 검색은 새 토큰으로 한다.
  @override
  Future<Place> details(String placeId) async {
    if (!enabled) throw const PlacesException(0, '키가 없어요');
    final url = _detailsUrl(placeId, {
      'languageCode': languageCode,
      if (_session != null) 'sessionToken': _session!,
    });
    try {
      final res = await _send('GET', url, _headers(fieldMask: 'id,displayName,location,addressComponents,formattedAddress'), null);
      _check(res);
      return parseDetails(jsonDecode(res.body) as Map<String, dynamic>);
    } finally {
      _session = null;
    }
  }

  /// 지도에서 짚은 곳 둘레의 장소(가까운 순). 지도에서 장소 고르기에 쓴다.
  /// [radius]는 미터(Places API 한도 50km 안으로 자른다). 세션 토큰은 쓰지 않는다.
  Future<List<Place>> nearby(double lat, double lng, {double radius = 80, int max = 6}) async {
    if (!enabled) return const [];
    final res = await _send(
      'POST',
      _nearbyUrl,
      _headers(fieldMask: 'places.id,places.displayName,places.location,places.addressComponents,places.formattedAddress'),
      jsonEncode({
        'locationRestriction': {
          'circle': {
            'center': {'latitude': lat, 'longitude': lng},
            'radius': radius.clamp(1, 50000),
          },
        },
        'maxResultCount': max.clamp(1, 20),
        'rankPreference': 'DISTANCE',
        'languageCode': languageCode,
      }),
    );
    _check(res);
    return parseNearby(jsonDecode(res.body) as Map<String, dynamic>);
  }

  static List<Place> parseNearby(Map<String, dynamic> j) => [
        for (final p in (j['places'] as List? ?? const []))
          if (parseDetails(p as Map<String, dynamic>) case final Place place when place.name.isNotEmpty) place,
      ];

  /// 고르지 않고 검색을 그만두면 세션을 버린다
  @override
  void endSession() => _session = null;

  Map<String, String> _headers({required String fieldMask}) => {
        'Content-Type': 'application/json; charset=utf-8',
        'X-Goog-Api-Key': _apiKey,
        'X-Goog-FieldMask': fieldMask,
      };

  static void _check(({int status, String body}) res) {
    if (res.status >= 200 && res.status < 300) return;
    String msg = res.body;
    try {
      msg = ((jsonDecode(res.body) as Map)['error'] as Map)['message'] as String;
    } catch (_) {}
    throw PlacesException(res.status, msg);
  }

  static List<PlaceSuggestion> parseAutocomplete(Map<String, dynamic> j) => [
        for (final s in (j['suggestions'] as List? ?? const []))
          if ((s as Map)['placePrediction'] case final Map p)
            PlaceSuggestion(
              placeId: p['placeId'] as String,
              mainText: _text(p['structuredFormat']?['mainText']) ?? _text(p['text']) ?? '',
              secondaryText: _text(p['structuredFormat']?['secondaryText']) ?? '',
            ),
      ];

  static Place parseDetails(Map<String, dynamic> j) {
    final loc = j['location'] as Map? ?? const {};
    String? country;
    for (final c in (j['addressComponents'] as List? ?? const [])) {
      final m = c as Map;
      if ((m['types'] as List? ?? const []).contains('country')) {
        country = (m['shortText'] as String?)?.toUpperCase();
        break;
      }
    }
    return Place(
      name: _text(j['displayName']) ?? '',
      placeId: j['id'] as String,
      lat: (loc['latitude'] as num? ?? 0).toDouble(),
      lng: (loc['longitude'] as num? ?? 0).toDouble(),
      countryCode: country,
      address: j['formattedAddress'] as String? ?? '',
    );
  }

  static String? _text(Object? v) => v is Map ? v['text'] as String? : null;

  String _uuid4() => uuid4(_random);
}

/// 세션 토큰용 UUID v4
String uuid4(Random random) {
    final b = List<int>.generate(16, (_) => random.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

class PlacesException implements Exception {
  const PlacesException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => 'Places API $status: $message';
}

final _client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

/// 기본 HTTP 전송(dart:io). 다른 서비스도 같이 쓴다.
Future<({int status, String body})> httpTransport(String method, Uri url, Map<String, String> headers, String? body) async {
  final req = await _client.openUrl(method, url);
  headers.forEach(req.headers.set);
  if (body != null) req.add(utf8.encode(body));
  final res = await req.close().timeout(const Duration(seconds: 10));
  return (status: res.statusCode, body: await res.transform(utf8.decoder).join());
}
