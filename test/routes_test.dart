import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/routes.dart';

Place _p(double lat, double lng) => Place(name: '', placeId: '', lat: lat, lng: lng);

void main() {
  test('profile: walk when close, drive when far, nothing over sea-scale distances or same spot', () {
    expect(routeProfile(0.01), isNull);
    expect(routeProfile(1.2), 'walking');
    expect(routeProfile(40), 'driving');
    expect(routeProfile(900), isNull);
  });

  test('parses Mapbox Directions geometry and distance', () {
    const body = '{"routes":[{"distance":12345,"geometry":{"type":"LineString","coordinates":[[141.3,43.0],[141.31,43.01],[141.35,43.06]]}}],"code":"Ok"}';
    final r = parseDirections(body)!;
    expect(r.points.length, 3);
    expect(r.points.last, (141.35, 43.06));
    expect(r.km, closeTo(12.345, 1e-9));
    expect(parseDirections('{"routes":[],"code":"NoRoute"}'), isNull);
  });

  test('upTo cuts the path at a length fraction', () {
    const leg = RouteLeg([(0, 0), (1, 0), (1, 1)], 2);
    expect(leg.upTo(0).length, 1);
    final half = leg.upTo(.5);
    expect(half.length, 2);
    expect(half.last.$1, closeTo(1, 1e-6));
    final three = leg.upTo(.75);
    expect(three.length, 3);
    expect(three.last.$2, closeTo(.5, 1e-3));
    expect(leg.upTo(1), leg.points);
  });

  test('fetches once, caches to file, falls back to straight line on failure', () async {
    final dir = await Directory.systemTemp.createTemp('routes');
    final file = File('${dir.path}/c.json');
    var calls = 0;
    final routes = JourneyRoutes(
      token: 'pk.test',
      cacheFile: () async => file,
      transport: (url) async {
        calls++;
        expect(url.path, contains('/driving/'));
        return (status: 200, body: '{"routes":[{"distance":20000,"geometry":{"coordinates":[[141.0,43.0],[141.2,43.1],[141.4,43.2]]}}]}');
      },
    );
    final a = _p(43.0, 141.0), b = _p(43.2, 141.4);
    final r1 = await routes.leg(a, b);
    final r2 = await routes.leg(a, b);
    expect(calls, 1);
    expect(r1.road, isTrue);
    expect(r2.km, 20);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    // 새로 켜도 파일에서 읽어 다시 묻지 않는다
    final again = JourneyRoutes(token: 'pk.test', cacheFile: () async => file, transport: (url) async => throw StateError('no network'));
    expect((await again.leg(a, b)).km, 20);

    final failing = JourneyRoutes(token: 'pk.test', cacheFile: () async => File('${dir.path}/none.json'), transport: (url) async => (status: 500, body: ''));
    final s = await failing.leg(a, b);
    expect(s.road, isFalse);
    expect(s.points.length, 2);
    await dir.delete(recursive: true);
  });
}
