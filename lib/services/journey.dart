import 'dart:math' as math;

import '../models/models.dart';

/// 여정 지도에 찍히는 한 곳: 장소를 검색해서 고른 일정.
class JourneyStop {
  const JourneyStop(this.item, this.place);
  final TripItem item;
  final Place place;
}

/// 일정 전체를 날짜·시간·입력 순으로 정렬한다(시간이 없는 일정은 그날 맨 뒤).
List<TripItem> journeyOrder(Iterable<TripItem> items) {
  final l = items.toList();
  l.sort((a, b) {
    final c = a.day.compareTo(b.day);
    if (c != 0) return c;
    final ta = a.time.isEmpty ? '99:99' : a.time, tb = b.time.isEmpty ? '99:99' : b.time;
    final t = ta.compareTo(tb);
    return t != 0 ? t : a.order.compareTo(b.order);
  });
  return l;
}

/// 지도에 이어 그릴 장소들, 여정 순서대로. 좌표가 없는 일정은 빠진다.
List<JourneyStop> journeyStops(Iterable<TripItem> items) {
  final out = <JourneyStop>[];
  for (final it in journeyOrder(items)) {
    final p = it.placeInfo;
    if (p == null) continue;
    out.add(JourneyStop(it, p));
  }
  return out;
}

const _earthKm = 6371.0088;

/// 두 좌표 사이 대권(직선) 거리, km
double haversineKm(double lat1, double lng1, double lat2, double lng2) {
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * _earthKm * math.asin(math.min(1.0, math.sqrt(a.toDouble())));
}

/// 여정 순서대로 장소 사이 직선거리를 더한 값, km
double journeyDistanceKm(List<JourneyStop> stops) {
  var sum = 0.0;
  for (var i = 1; i < stops.length; i++) {
    final a = stops[i - 1].place, b = stops[i].place;
    sum += haversineKm(a.lat, a.lng, b.lat, b.lng);
  }
  return sum;
}

/// 일정이 하나 이상 있고 모두 체크했는지(여행 마치기 버튼)
bool allItemsDone(Iterable<TripItem> items) => items.isNotEmpty && items.every((e) => e.done);

/// 지도에 모두 담을 경계 (남서, 북동). 장소가 없으면 null.
({double south, double west, double north, double east})? journeyBounds(List<JourneyStop> stops) {
  if (stops.isEmpty) return null;
  var s = stops.first.place.lat, n = s, w = stops.first.place.lng, e = w;
  for (final st in stops.skip(1)) {
    s = math.min(s, st.place.lat);
    n = math.max(n, st.place.lat);
    w = math.min(w, st.place.lng);
    e = math.max(e, st.place.lng);
  }
  return (south: s, west: w, north: n, east: e);
}

/// 화면에서 [px]보다 가까운 점들을 한 묶음으로(여정 순서대로, 묶음의 첫 점이 기준).
/// 지도 확대 수준 [zoom]은 Mapbox 기준(512px 타일). 반환값은 묶음마다 원래 순번 목록.
List<List<int>> clusterByScreen(List<(double lat, double lng)> pts, double zoom, {double px = 64}) {
  final world = 512 * math.pow(2, zoom).toDouble();
  (double, double) xy((double, double) p) {
    final lat = p.$1.clamp(-85.0, 85.0) * math.pi / 180;
    final x = (p.$2 + 180) / 360 * world;
    final y = (1 - math.log(math.tan(lat) + 1 / math.cos(lat)) / math.pi) / 2 * world;
    return (x, y);
  }

  final anchors = <(double, double)>[];
  final out = <List<int>>[];
  for (var i = 0; i < pts.length; i++) {
    final q = xy(pts[i]);
    var hit = -1;
    for (var c = 0; c < anchors.length; c++) {
      final dx = anchors[c].$1 - q.$1, dy = anchors[c].$2 - q.$2;
      if (dx * dx + dy * dy < px * px) {
        hit = c;
        break;
      }
    }
    if (hit < 0) {
      anchors.add(q);
      out.add([i]);
    } else {
      out[hit].add(i);
    }
  }
  return out;
}
