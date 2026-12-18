import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/places.dart';
import 'package:stamply/widgets/place_map.dart';

/// 보낸 요청을 기록하고 정해 둔 응답을 돌려주는 가짜 HTTP
class FakeTransport {
  final requests = <({String method, Uri url, Map<String, String> headers, Map<String, dynamic>? body})>[];
  ({int status, String body}) Function(String method, Uri url) respond = (_, __) => (status: 200, body: '{}');

  Future<({int status, String body})> call(String method, Uri url, Map<String, String> headers, String? body) async {
    requests.add((method: method, url: url, headers: headers, body: body == null ? null : jsonDecode(body) as Map<String, dynamic>));
    return respond(method, url);
  }
}

const autocompleteJson = '''
{"suggestions": [
  {"placePrediction": {"placeId": "ChIJ-otaru", "text": {"text": "오타루 운하, 일본 홋카이도 오타루시"},
    "structuredFormat": {"mainText": {"text": "오타루 운하"}, "secondaryText": {"text": "일본 홋카이도 오타루시"}}}},
  {"queryPrediction": {"text": {"text": "오타루 맛집"}}},
  {"placePrediction": {"placeId": "ChIJ-noformat", "text": {"text": "오타루역"}}}
]}''';

const detailsJson = '''
{"id": "ChIJ-otaru", "displayName": {"text": "오타루 운하", "languageCode": "ko"},
 "formattedAddress": "일본 〒047-0007 Hokkaido, Otaru, Minatomachi, 5",
 "location": {"latitude": 43.1990, "longitude": 141.0006},
 "addressComponents": [
   {"longText": "오타루시", "shortText": "오타루시", "types": ["locality", "political"]},
   {"longText": "일본", "shortText": "jp", "types": ["country", "political"]}
 ]}''';

void main() {
  late FakeTransport http;
  late PlacesClient client;

  setUp(() {
    http = FakeTransport();
    client = PlacesClient(apiKey: 'test-key', transport: http.call, random: Random(1));
  });

  test('자동완성 후보를 읽는다(검색어 후보는 건너뛰고, 이름 칸이 없으면 전체 문구)', () async {
    http.respond = (_, __) => (status: 200, body: autocompleteJson);
    final r = await client.autocomplete('오타루');
    expect(r.map((s) => (s.placeId, s.mainText, s.secondaryText)), [
      ('ChIJ-otaru', '오타루 운하', '일본 홋카이도 오타루시'),
      ('ChIJ-noformat', '오타루역', ''),
    ]);
    final req = http.requests.single;
    expect((req.method, req.url.toString()), ('POST', 'https://places.googleapis.com/v1/places:autocomplete'));
    expect(req.headers['X-Goog-Api-Key'], 'test-key');
    expect(req.headers['X-Goog-FieldMask'], contains('placePrediction.placeId'));
    expect((req.body!['input'], req.body!['languageCode']), ('오타루', 'ko'));
  });

  test('한 세션 안의 자동완성은 같은 토큰, 고르면 그 토큰으로 상세 조회 후 새 토큰', () async {
    http.respond = (m, _) => (status: 200, body: m == 'POST' ? autocompleteJson : detailsJson);
    await client.autocomplete('오');
    await client.autocomplete('오타');
    await client.autocomplete('오타루');
    final tokens = http.requests.map((r) => r.body!['sessionToken']).toSet();
    expect(tokens.length, 1);
    final token = tokens.single as String;
    expect(token, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));

    await client.details('ChIJ-otaru');
    final d = http.requests.last;
    expect((d.method, d.url.path), ('GET', '/v1/places/ChIJ-otaru'));
    expect(d.url.queryParameters['sessionToken'], token);
    expect(d.headers['X-Goog-FieldMask'], 'id,displayName,location,addressComponents,formattedAddress');

    await client.autocomplete('삿포로');
    expect(http.requests.last.body!['sessionToken'], isNot(token));
  });

  test('검색을 그만두면 세션을 버린다', () async {
    http.respond = (_, __) => (status: 200, body: autocompleteJson);
    await client.autocomplete('오');
    final first = http.requests.last.body!['sessionToken'];
    client.endSession();
    await client.autocomplete('오');
    expect(http.requests.last.body!['sessionToken'], isNot(first));
  });

  test('상세 조회에서 이름, 좌표, 국가 코드(대문자 ISO 3166-1 alpha-2)를 받는다', () async {
    http.respond = (_, __) => (status: 200, body: detailsJson);
    final p = await client.details('ChIJ-otaru');
    expect((p.name, p.placeId, p.lat, p.lng, p.countryCode), ('오타루 운하', 'ChIJ-otaru', 43.1990, 141.0006, 'JP'));
    expect(p.address, contains('Otaru'));
  });

  test('국가 정보가 없으면 국가 코드는 null(바다·남극 등)', () {
    final p = PlacesClient.parseDetails({'id': 'x', 'displayName': {'text': '어딘가'}, 'location': {'latitude': 1, 'longitude': 2}});
    expect((p.countryCode, p.lat, p.lng), (null, 1.0, 2.0));
  });

  test('오류 응답은 Google이 준 메시지로 예외', () async {
    http.respond = (_, __) => (status: 403, body: '{"error": {"code": 403, "message": "API key not valid.", "status": "PERMISSION_DENIED"}}');
    expect(
      () => client.autocomplete('오타루'),
      throwsA(isA<PlacesException>().having((e) => e.status, 'status', 403).having((e) => e.message, 'message', 'API key not valid.')),
    );
  });

  test('키가 없으면 요청하지 않는다', () async {
    final off = PlacesClient(apiKey: '', transport: http.call);
    expect(off.enabled, isFalse);
    expect(await off.autocomplete('오타루'), isEmpty);
    expect(http.requests, isEmpty);
  });

  test('빈 검색어는 요청하지 않는다', () async {
    expect(await client.autocomplete('   '), isEmpty);
    expect(http.requests, isEmpty);
  });

  test('구글 지도 링크: 고른 장소는 좌표와 placeId, 직접 적은 장소는 이름으로 찾는다', () {
    const p = Place(name: '오타루 운하', placeId: 'ChIJ-otaru', lat: 43.199, lng: 141.0006, countryCode: 'JP');
    final u = googleMapsUrl(name: '오타루 운하', place: p);
    expect(u.queryParameters, {'api': '1', 'query': '43.199,141.0006', 'query_place_id': 'ChIJ-otaru'});
    expect(googleMapsUrl(name: '편의점').queryParameters, {'api': '1', 'query': '편의점'});
  });

  test('일정 JSON에 고른 장소가 함께 실린다', () {
    final it = TripItem(id: 'i', tripId: 't', day: 'd', text: 't', place: '오타루 운하',
        placeInfo: const Place(name: '오타루 운하', placeId: 'ChIJ-otaru', lat: 43.199, lng: 141.0006, countryCode: 'JP'));
    final back = TripItem.fromJson(jsonDecode(jsonEncode(it.toJson())) as Map<String, dynamic>);
    expect(back.placeInfo, it.placeInfo);
    expect(TripItem.fromJson({'id': 'i', 'day': 'd', 'text': 't'}).placeInfo, isNull);
  });
}
