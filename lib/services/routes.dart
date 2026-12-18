import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import 'journey.dart';
import 'mapbox.dart';

/// 두 장소 사이 경로: 실제 길을 따라가는 점들([lng, lat])과 길이(km).
/// 길을 못 찾았으면(바다 건너, 너무 먼 곳, 오프라인) 두 점을 잇는 직선이다.
class RouteLeg {
  const RouteLeg(this.points, this.km, {this.road = true});
  final List<(double lng, double lat)> points;
  final double km;

  /// 길을 따라간 경로인지(아니면 직선)
  final bool road;

  factory RouteLeg.straight(Place a, Place b) => RouteLeg([(a.lng, a.lat), (b.lng, b.lat)], haversineKm(a.lat, a.lng, b.lat, b.lng), road: false);

  Map<String, dynamic> toJson() => {
        'p': [
          for (final p in points) [p.$1, p.$2]
        ],
        'km': km
      };
  factory RouteLeg.fromJson(Map<String, dynamic> j) => RouteLeg([for (final p in j['p'] as List) (((p as List)[0] as num).toDouble(), (p[1] as num).toDouble())], (j['km'] as num).toDouble());

  /// 경로 위 [t](0~1, 길이 비율)까지의 점들. 마지막 점은 그 위치에 정확히 놓인다.
  List<(double, double)> upTo(double t) {
    if (points.length < 2 || t >= 1) return points;
    if (t <= 0) return [points.first];
    final seg = <double>[];
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      final d = _flatDist(points[i - 1], points[i]);
      seg.add(d);
      total += d;
    }
    if (total == 0) return [points.first];
    var want = total * t;
    final out = [points.first];
    for (var i = 1; i < points.length; i++) {
      final d = seg[i - 1];
      if (want <= d) {
        final f = d == 0 ? 0.0 : want / d;
        final a = points[i - 1], b = points[i];
        out.add((a.$1 + (b.$1 - a.$1) * f, a.$2 + (b.$2 - a.$2) * f));
        return out;
      }
      want -= d;
      out.add(points[i]);
    }
    return out;
  }

  /// 짧은 구간 길이 비교용(위도에 따른 경도 축소만 반영)
  static double _flatDist((double, double) a, (double, double) b) {
    final k = math.cos((a.$2 + b.$2) / 2 * math.pi / 180);
    final dx = (b.$1 - a.$1) * k, dy = b.$2 - a.$2;
    return math.sqrt(dx * dx + dy * dy);
  }
}

/// 걸어서 갈 만한 거리면 걷는 길, 아니면 차로 가는 길. 너무 멀면 길을 찾지 않는다(비행기·배).
String? routeProfile(double km) {
  if (km < .03) return null;
  if (km <= 2.5) return 'walking';
  if (km <= 600) return 'driving';
  return null;
}

String _key(Place a, Place b, String profile) => '$profile:${a.lng.toStringAsFixed(5)},${a.lat.toStringAsFixed(5)};${b.lng.toStringAsFixed(5)},${b.lat.toStringAsFixed(5)}';

typedef RouteTransport = Future<({int status, String body})> Function(Uri url);

/// Mapbox Directions API 응답에서 첫 경로를 꺼낸다. 없으면 null.
RouteLeg? parseDirections(String body) {
  final j = jsonDecode(body) as Map<String, dynamic>;
  final routes = j['routes'] as List?;
  if (routes == null || routes.isEmpty) return null;
  final r = routes.first as Map<String, dynamic>;
  final coords = (r['geometry'] as Map<String, dynamic>)['coordinates'] as List;
  if (coords.length < 2) return null;
  return RouteLeg([for (final c in coords) (((c as List)[0] as num).toDouble(), (c[1] as num).toDouble())], ((r['distance'] as num?) ?? 0) / 1000);
}

/// 장소 사이 실제 길 경로(Mapbox Directions). 한 번 찾은 길은 기기에 저장해 다시 묻지 않는다.
class JourneyRoutes {
  JourneyRoutes({RouteTransport? transport, this.token = mapboxToken, Future<File> Function()? cacheFile})
      : _transport = transport ?? _httpTransport,
        _cacheFile = cacheFile ?? _defaultCacheFile;

  static final instance = JourneyRoutes();

  final RouteTransport _transport;
  final String token;
  final Future<File> Function() _cacheFile;
  Map<String, RouteLeg>? _cache;
  final _inflight = <String, Future<RouteLeg?>>{};

  /// 이미 받아 둔 경로만(기다리지 않음). 없으면 직선.
  RouteLeg cached(Place a, Place b) {
    final km = haversineKm(a.lat, a.lng, b.lat, b.lng);
    final p = routeProfile(km);
    if (p == null) return RouteLeg.straight(a, b);
    return _cache?[_key(a, b, p)] ?? RouteLeg.straight(a, b);
  }

  /// 여정 순서대로 각 구간의 경로
  Future<List<RouteLeg>> legs(List<JourneyStop> stops) async {
    await _load();
    return Future.wait([for (var i = 1; i < stops.length; i++) leg(stops[i - 1].place, stops[i].place)]);
  }

  Future<RouteLeg> leg(Place a, Place b) async {
    final km = haversineKm(a.lat, a.lng, b.lat, b.lng);
    final p = routeProfile(km);
    if (p == null || token.isEmpty) return RouteLeg.straight(a, b);
    await _load();
    final k = _key(a, b, p);
    final hit = _cache![k];
    if (hit != null) return hit;
    final r = await (_inflight[k] ??= _fetch(a, b, p).whenComplete(() {
      _inflight.remove(k); // 블록으로: remove가 돌려주는 Future를 기다리면 자기 자신을 기다리게 된다
    }));
    if (r == null) return RouteLeg.straight(a, b);
    _cache![k] = r;
    _save();
    return r;
  }

  Future<RouteLeg?> _fetch(Place a, Place b, String profile) async {
    final url = Uri.https('api.mapbox.com', '/directions/v5/mapbox/$profile/${a.lng},${a.lat};${b.lng},${b.lat}', {
      'geometries': 'geojson',
      'overview': 'full',
      'access_token': token,
    });
    try {
      final res = await _transport(url);
      if (res.status != 200) {
        debugPrint('길 찾기 실패 ${res.status}');
        return null;
      }
      return parseDirections(res.body);
    } catch (e) {
      debugPrint('길 찾기 실패: $e');
      return null;
    }
  }

  Future<void> _load() async {
    if (_cache != null) return;
    _cache = {};
    try {
      final f = await _cacheFile();
      if (await f.exists()) {
        final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
        j.forEach((k, v) => _cache![k] = RouteLeg.fromJson(v as Map<String, dynamic>));
      }
    } catch (_) {}
  }

  Timer? _saveTimer;
  void _save() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 500), () async {
      try {
        final f = await _cacheFile();
        await f.writeAsString(jsonEncode({for (final e in _cache!.entries) e.key: e.value.toJson()}));
      } catch (_) {}
    });
  }

  static Future<File> _defaultCacheFile() async => File('${(await getApplicationSupportDirectory()).path}/routes_cache.json');
}

final _client = HttpClient()..connectionTimeout = const Duration(seconds: 8);

Future<({int status, String body})> _httpTransport(Uri url) async {
  final req = await _client.getUrl(url);
  final res = await req.close().timeout(const Duration(seconds: 12));
  return (status: res.statusCode, body: await res.transform(utf8.decoder).join());
}

/// 여정 전체 거리: 길을 찾은 구간은 길 길이, 나머지는 직선
double legsKm(List<RouteLeg> legs) => legs.fold(0.0, (s, l) => s + l.km);
