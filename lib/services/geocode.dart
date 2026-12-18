import 'dart:convert';

import '../models/models.dart';
import 'places.dart';

/// Mapbox 공개 토큰. lib/services/mapbox.dart와 같은 값(이 파일은 지도 SDK 없이 테스트할 수 있게 따로 읽는다).
const _mapboxToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');

/// 지도에서 짚은 좌표의 주소·도시·나라를 알려준다(Mapbox Geocoding v6 역지오코딩).
/// 근처에 Google 장소가 없거나 Places 키가 없을 때 "이 위치"의 이름과 국가 코드를 채운다.
class ReverseGeocoder {
  ReverseGeocoder({String token = _mapboxToken, PlacesTransport? transport, this.language = 'ko'})
      : _token = token,
        _send = transport ?? httpTransport;

  final String _token;
  final PlacesTransport _send;
  final String language;

  bool get enabled => _token.isNotEmpty;

  /// 좌표의 장소 하나. 찾지 못하면 null.
  Future<Place?> lookup(double lat, double lng) async {
    if (!enabled) return null;
    final url = Uri.https('api.mapbox.com', '/search/geocode/v6/reverse', {
      'longitude': lng.toStringAsFixed(6),
      'latitude': lat.toStringAsFixed(6),
      'language': language,
      'limit': '1',
      'access_token': _token,
    });
    final res = await _send('GET', url, const {}, null);
    if (res.status < 200 || res.status >= 300) throw PlacesException(res.status, res.body);
    return parse(jsonDecode(res.body) as Map<String, dynamic>, lat: lat, lng: lng);
  }

  /// 응답의 첫 결과를 장소로. 이름은 가장 구체적인 이름(주소면 "도로명 번지"), 좌표는 짚은 곳 그대로.
  static Place? parse(Map<String, dynamic> j, {required double lat, required double lng}) {
    final fs = j['features'] as List? ?? const [];
    if (fs.isEmpty) return null;
    final p = ((fs.first as Map)['properties'] as Map?) ?? const {};
    final ctx = (p['context'] as Map?) ?? const {};
    final name = (p['name'] as String?)?.trim() ?? '';
    final country = ((ctx['country'] as Map?)?['country_code'] as String?)?.toUpperCase();
    if (name.isEmpty && country == null) return null;
    return Place(
      name: name.isNotEmpty ? name : ((ctx['country'] as Map?)?['name'] as String? ?? ''),
      placeId: '',
      lat: lat,
      lng: lng,
      countryCode: country,
      address: (p['full_address'] as String?) ?? (p['place_formatted'] as String?) ?? '',
    );
  }
}
