import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/geocode.dart';
import 'package:stamply/services/places.dart';
import 'package:stamply/state/trip_store.dart';
import 'package:stamply/widgets/place_picker.dart';

import 'helpers.dart';

/// 보낸 요청을 기록하고 정해 둔 응답을 돌려주는 가짜 HTTP
class _Fake {
  final requests = <({String method, Uri url, Map<String, String> headers, String? body})>[];
  String response = '{}';
  int status = 200;
  Future<({int status, String body})> call(String method, Uri url, Map<String, String> headers, String? body) async {
    requests.add((method: method, url: url, headers: headers, body: body));
    return (status: status, body: response);
  }
}

const _nearbyJson = '''
{"places": [
  {"id": "ChIJ-cafe", "displayName": {"text": "르타오 본점"}, "formattedAddress": "일본 홋카이도 오타루시",
   "location": {"latitude": 43.1975, "longitude": 141.0035},
   "addressComponents": [{"shortText": "jp", "types": ["country", "political"]}]},
  {"id": "ChIJ-noname", "displayName": {"text": ""}, "location": {"latitude": 43.19, "longitude": 141.0}}
]}''';

const _reverseJson = '''
{"type": "FeatureCollection", "features": [
  {"type": "Feature", "properties": {
    "name": "Sakaimachi-dori 6", "full_address": "Sakaimachi-dori 6, Otaru, Hokkaido, Japan",
    "context": {"country": {"name": "Japan", "country_code": "jp"}, "place": {"name": "Otaru"}}}}
]}''';

void main() {
  group('주변 장소(지도에서 고르기)', () {
    test('핀 둘레를 가까운 순으로 찾고, 이름 없는 장소는 뺀다', () async {
      final http = _Fake()..response = _nearbyJson;
      final client = PlacesClient(apiKey: 'k', transport: http.call);
      final r = await client.nearby(43.1976, 141.0034, radius: 60);
      expect(r.map((p) => p.name), ['르타오 본점']);
      expect(r.single.countryCode, 'JP');
      final req = http.requests.single;
      expect(req.url.toString(), 'https://places.googleapis.com/v1/places:searchNearby');
      expect(req.headers['X-Goog-FieldMask'], contains('places.addressComponents'));
      final body = jsonDecode(req.body!) as Map<String, dynamic>;
      expect(body['rankPreference'], 'DISTANCE');
      expect(body['locationRestriction']['circle']['radius'], 60);
      expect(body['locationRestriction']['circle']['center'], {'latitude': 43.1976, 'longitude': 141.0034});
    });

    test('키가 없으면 부르지 않는다', () async {
      final http = _Fake();
      expect(await PlacesClient(apiKey: '', transport: http.call).nearby(0, 0), isEmpty);
      expect(http.requests, isEmpty);
    });

    test('확대할수록 좁은 반경, 25m~2km 사이', () {
      expect(nearbyRadiusForZoom(17), 45);
      expect(nearbyRadiusForZoom(16), 90);
      expect(nearbyRadiusForZoom(20), 25);
      expect(nearbyRadiusForZoom(5), 2000);
    });
  });

  group('역지오코딩', () {
    test('주소 이름과 국가 코드를 받고, 좌표는 핀 자리 그대로', () async {
      final http = _Fake()..response = _reverseJson;
      final geo = ReverseGeocoder(token: 'pk.test', transport: http.call);
      final p = await geo.lookup(43.19, 141.0);
      expect(p!.name, 'Sakaimachi-dori 6');
      expect(p.countryCode, 'JP');
      expect(p.address, 'Sakaimachi-dori 6, Otaru, Hokkaido, Japan');
      expect((p.lat, p.lng), (43.19, 141.0));
      expect(p.placeId, '');
      final url = http.requests.single.url;
      expect(url.host, 'api.mapbox.com');
      expect(url.path, '/search/geocode/v6/reverse');
      expect(url.queryParameters['latitude'], '43.190000');
      expect(url.queryParameters['access_token'], 'pk.test');
    });

    test('결과가 없으면 null, 토큰이 없으면 부르지 않는다', () async {
      final http = _Fake()..response = '{"features": []}';
      expect(await ReverseGeocoder(token: 'pk', transport: http.call).lookup(0, 0), isNull);
      final none = _Fake();
      expect(await ReverseGeocoder(token: '', transport: none.call).lookup(0, 0), isNull);
      expect(none.requests, isEmpty);
    });

    test('오류 응답은 예외', () async {
      final http = _Fake()..status = 401;
      expect(ReverseGeocoder(token: 'pk', transport: http.call).lookup(0, 0), throwsA(isA<PlacesException>()));
    });
  });

  group('지도를 처음 열 곳', () {
    late TripRepository repo;
    late TripStore store;
    setUp(() async {
      repo = memoryRepo();
      await repo.saveTrip(Trip(id: 't1', title: 'Hokkaido'));
      store = await TripStore.open(repo, tripId: 't1');
    });
    tearDown(() => repo.db.close());

    Place at(String name) => Place(name: name, placeId: name, lat: 1, lng: 2);
    TripItem it(String id, String day, {Place? place}) => TripItem(id: id, tripId: 't1', day: day, text: id, placeInfo: place);

    test('같은 날, 없으면 가장 가까운 날의 장소. 자기 자신은 뺀다', () {
      store.items = [
        it('self', '2026-11-05', place: at('self')),
        it('far', '2026-11-01', place: at('far')),
        it('near', '2026-11-06', place: at('near')),
        it('noPlace', '2026-11-05'),
      ];
      expect(store.nearPlace('2026-11-05', exceptId: 'self')?.name, 'near');
      expect(store.nearPlace('2026-11-05')?.name, 'self');
    });

    test('장소가 하나도 없으면 null', () {
      store.items = [it('a', '2026-11-05')];
      expect(store.nearPlace('2026-11-05'), isNull);
    });
  });
}
