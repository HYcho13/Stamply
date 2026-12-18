import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/mapbox_search.dart';
import 'package:stamply/services/places.dart';
import 'package:stamply/widgets/place_map.dart';

class _Fake {
  final urls = <Uri>[];
  String Function(Uri url) respond = (_) => '{}';
  int status = 200;
  Future<({int status, String body})> call(String method, Uri url, Map<String, String> headers, String? body) async {
    urls.add(url);
    return (status: status, body: respond(url));
  }
}

const _suggest = '''
{"suggestions": [
  {"name": "삿포로 TV타워", "mapbox_id": "dXJuOm1ieHBvaTp0dg", "feature_type": "poi", "place_formatted": "일본 홋카이도 삿포로시"},
  {"name": "카페", "mapbox_id": "cafe", "feature_type": "category"},
  {"name": "오타루 운하", "mapbox_id": "b3RhcnU", "feature_type": "poi", "full_address": "Otaru, Hokkaido, Japan"}
]}''';

const _retrieve = '''
{"type": "FeatureCollection", "features": [
  {"type": "Feature", "geometry": {"type": "Point", "coordinates": [141.3564, 43.0611]},
   "properties": {"name": "삿포로 TV타워", "mapbox_id": "dXJuOm1ieHBvaTp0dg", "full_address": "일본 홋카이도 삿포로시 주오구 오도리니시 1",
     "coordinates": {"latitude": 43.0611, "longitude": 141.3564},
     "context": {"country": {"name": "일본", "country_code": "jp"}}}}
]}''';

void main() {
  test('자동완성은 세션 토큰을 이어 쓰고, 카테고리 후보는 뺀다', () async {
    final http = _Fake()..respond = (_) => _suggest;
    final s = MapboxSearch(token: 'pk.t', transport: http.call, random: Random(1));
    final r = await s.autocomplete('삿포로');
    await s.autocomplete('삿포로 TV');
    expect(r.map((e) => e.mainText), ['삿포로 TV타워', '오타루 운하']);
    expect(r.first.secondaryText, '일본 홋카이도 삿포로시');
    expect(r.last.secondaryText, 'Otaru, Hokkaido, Japan');
    final u = http.urls.first;
    expect(u.host, 'api.mapbox.com');
    expect(u.path, '/search/searchbox/v1/suggest');
    expect(u.queryParameters['q'], '삿포로');
    expect(u.queryParameters['access_token'], 'pk.t');
    expect(http.urls[1].queryParameters['session_token'], u.queryParameters['session_token']);
  });

  test('고르면 좌표·국가 코드를 받고 다음 검색은 새 세션', () async {
    final http = _Fake()..respond = (u) => u.path.contains('retrieve') ? _retrieve : _suggest;
    final s = MapboxSearch(token: 'pk.t', transport: http.call, random: Random(2));
    await s.autocomplete('tv');
    final first = s.sessionToken;
    final p = await s.details('dXJuOm1ieHBvaTp0dg');
    expect(p.name, '삿포로 TV타워');
    expect((p.lat, p.lng), (43.0611, 141.3564));
    expect(p.countryCode, 'JP');
    expect(p.placeId, 'mapbox:dXJuOm1ieHBvaTp0dg');
    expect(http.urls.last.path, '/search/searchbox/v1/retrieve/dXJuOm1ieHBvaTp0dg');
    expect(http.urls.last.queryParameters['session_token'], first);
    expect(s.sessionToken, isNot(first));
  });

  test('여행지 근처를 먼저, 모르면 proximity를 보내지 않는다', () async {
    final http = _Fake()..respond = (_) => _suggest;
    final s = MapboxSearch(token: 'pk.t', transport: http.call);
    await s.autocomplete('sapporo');
    expect(http.urls.last.queryParameters.containsKey('proximity'), isFalse);
    await s.autocomplete('sapporo', near: const Place(name: '오타루역', placeId: '', lat: 43.1979, lng: 140.9937));
    expect(http.urls.last.queryParameters['proximity'], '140.99370,43.19790');
  });

  test('토큰이 없으면 꺼져 있고 부르지 않는다', () async {
    final http = _Fake();
    final s = MapboxSearch(token: '', transport: http.call);
    expect(s.enabled, isFalse);
    expect(await s.autocomplete('x'), isEmpty);
    expect(http.urls, isEmpty);
  });

  test('오류 응답은 예외', () async {
    final http = _Fake()..status = 401..respond = (_) => '{"message": "Not Authorized - Invalid Token"}';
    expect(MapboxSearch(token: 'pk', transport: http.call).autocomplete('x'), throwsA(isA<PlacesException>()));
  });

  test('Mapbox 장소는 구글 지도 링크에 place id를 넣지 않는다', () {
    const p = Place(name: 'TV타워', placeId: 'mapbox:abc', lat: 43.06, lng: 141.35, countryCode: 'JP');
    expect(googleMapsUrl(name: p.name, place: p).queryParameters.containsKey('query_place_id'), isFalse);
  });
}
