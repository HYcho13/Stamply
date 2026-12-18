import 'package:flutter_test/flutter_test.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/journey.dart';
import 'package:stamply/services/trip_steps.dart';

import 'helpers.dart';

Place _p(String id, double lat, double lng) => Place(name: id, placeId: id, lat: lat, lng: lng);

TripItem _at(String id, String day, String time, Place? p, {int order = 0, bool done = false}) => item(id, day, time, order: order, done: done)..placeInfo = p;

void main() {
  test('haversine: Seoul to Busan is about 325 km', () {
    final d = haversineKm(37.5665, 126.9780, 35.1796, 129.0756);
    expect(d, closeTo(325, 3));
    expect(haversineKm(10, 20, 10, 20), 0);
  });

  test('stops follow day, then time (blank last), then order; items without a place are left out', () {
    final a = _p('a', 35.0, 135.0), b = _p('b', 35.1, 135.1), c = _p('c', 35.2, 135.2);
    final items = [
      _at('late', '2026-11-04', '', c),
      _at('noPlace', '2026-11-04', '09:00', null),
      _at('second', '2026-11-04', '10:00', b, order: 2),
      _at('first', '2026-11-04', '10:00', a, order: 1),
      _at('prevDay', '2026-11-03', '23:00', c),
    ];
    expect(journeyStops(items).map((s) => s.item.id), ['prevDay', 'first', 'second', 'late']);
    expect(journeyOrder(items).map((e) => e.id), ['prevDay', 'noPlace', 'first', 'second', 'late']);
  });

  test('distance adds each leg in order', () {
    final stops = journeyStops([
      _at('1', '2026-11-04', '09:00', _p('s', 37.5665, 126.9780)),
      _at('2', '2026-11-04', '12:00', _p('b', 35.1796, 129.0756)),
      _at('3', '2026-11-05', '09:00', _p('s2', 37.5665, 126.9780)),
    ]);
    expect(journeyDistanceKm(stops), closeTo(650, 6));
    expect(journeyDistanceKm(stops.take(1).toList()), 0);
    expect(journeyDistanceKm(const []), 0);
  });

  test('all done needs at least one item', () {
    expect(allItemsDone(const []), isFalse);
    expect(allItemsDone([item('a', '2026-11-04', '', done: true), item('b', '2026-11-04', '', done: false)]), isFalse);
    expect(allItemsDone([item('a', '2026-11-04', '', done: true)]), isTrue);
  });

  test('bounds cover every stop', () {
    final stops = journeyStops([
      _at('1', '2026-11-04', '09:00', _p('a', 35.0, 139.0)),
      _at('2', '2026-11-04', '10:00', _p('b', 34.0, 135.5)),
    ]);
    final b = journeyBounds(stops)!;
    expect((b.south, b.west, b.north, b.east), (34.0, 135.5, 35.0, 139.0));
    expect(journeyBounds(const []), isNull);
  });

  test('steps range: trip days, whole last day, never past now', () {
    final trip = Trip(id: 't', title: 'x', startDay: '2026-11-03', endDay: '2026-11-06');
    final r = tripStepsRange(trip, const [], DateTime(2026, 12, 9))!;
    expect((r.start, r.end), (DateTime(2026, 11, 3), DateTime(2026, 11, 7)));
    // 여행 중이면 지금까지
    final now = DateTime(2026, 11, 5, 15, 30);
    expect(tripStepsRange(trip, const [], now)!.end, now);
    // 기간이 없으면 일정 날짜로
    final noDates = Trip(id: 't', title: 'x');
    final r2 = tripStepsRange(noDates, [item('a', '2026-11-04', ''), item('b', '2026-11-02', '')], DateTime(2026, 12, 9))!;
    expect((r2.start, r2.end), (DateTime(2026, 11, 2), DateTime(2026, 11, 5)));
    expect(tripStepsRange(noDates, const [], DateTime(2026, 12, 9)), isNull);
    // 아직 시작 전
    expect(tripStepsRange(trip, const [], DateTime(2026, 11, 1)), isNull);
  });

  test('cluster: close pins merge when zoomed out, split when zoomed in', () {
    // 신치토세 공항과 포켓몬 스토어(약 50m), 삿포로 TV타워(약 40km)
    const pts = [(42.7752, 141.6923), (42.7757, 141.6926), (43.0611, 141.3564)];
    expect(clusterByScreen(pts, 9), [
      [0, 1],
      [2],
    ]);
    expect(clusterByScreen(pts, 19), [
      [0],
      [1],
      [2],
    ]);
    expect(clusterByScreen(pts, 3), [
      [0, 1, 2],
    ]);
    expect(clusterByScreen(const [], 10), isEmpty);
  });
}
