import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/trip_repository.dart';
import '../models/models.dart';
import '../services/marks.dart';
import '../services/media_files.dart';
import 'trip_store.dart';

/// 홈 폴더 하나에 필요한 여행 요약
class TripSummary {
  TripSummary({
    required this.trip,
    required this.postcardCount,
    required this.covers,
    required this.itemCount,
    this.photos = const [],
    this.focusPath,
    this.firstDay,
    this.lastDay,
    this.visited = const {},
    this.seals = const {},
  });

  final Trip trip;
  final int postcardCount;
  final int itemCount;

  /// 폴더 위로 꽂아 보일 엽서(최대 [maxCovers]장, 여행 앞·가운데·끝에서 고르게)
  final List<TripItem> covers;

  /// 폴더에 꽂힌 사진(영상 제외, 최대 3장)
  final List<MediaItem> photos;

  /// 여행 배경이 엽서일 때 마지막으로 보던 엽서 사진. [photos]의 첫 자리에 꽂힌다.
  final String? focusPath;

  /// 여행 기간. 여행에 정한 날짜가 없으면 일정 날짜에서 잡는다.
  final String? firstDay, lastDay;

  /// 이 여행으로 다녀온 나라 → 처음 다녀온 날(끝낸 일정 기준)
  final Map<String, String> visited;

  /// 이 여행의 여권 도장: 도장 키('JP-tokyo', 도시를 못 찾으면 'JP') → 처음 다녀온 날
  final Map<String, String> seals;

  bool get isPlanOnly => postcardCount == 0;

  /// 같은 우표가 나오는 곳에 이 여행보다 먼저 간 횟수([stampVisits]). 폴더 우표가 두 번째 그림으로 바뀐다.
  int stampVisit = 0;

  static const maxCovers = 3;

  /// [focus]는 여행에서 마지막으로 보던 엽서 사진의 경로. 그 여행 엽서에 아직 있으면
  /// 폴더 첫 자리에 꽂고, 나머지는 원래 순서대로 잇는다.
  factory TripSummary.of(Trip trip, List<TripItem> items, {String? focus}) {
    final cards = sortedCards(items);
    final days = items.map((e) => e.day).toList()..sort();
    final all = [for (final c in cards) ...c.card!.media];
    final f = focus == null ? null : all.where((m) => m.path == focus).firstOrNull;
    final photos = folderPhotos(all, focus: f);
    return TripSummary(
      trip: trip,
      postcardCount: cards.length,
      itemCount: items.length,
      covers: pickCovers(cards),
      photos: photos,
      focusPath: f?.path,
      firstDay: trip.startDay ?? days.firstOrNull,
      lastDay: trip.endDay ?? days.lastOrNull,
      visited: visitedCountries(trip, items),
      seals: visitedSeals(trip, items),
    );
  }

  /// 폴더에 꽂을 사진 최대 3장(영상 제외, 같은 사진은 한 번). [focus]가 있으면 첫 자리(왼쪽)에
  /// 두고 나머지는 원래 순서로 잇는다. [focus]는 영상이어도 된다(첫 장면이 보인다).
  static List<MediaItem> folderPhotos(List<MediaItem> media, {MediaItem? focus}) {
    final rest = <MediaItem>[];
    for (final m in media) {
      if (m.isVideo || m.path == focus?.path || rest.any((x) => x.path == m.path)) continue;
      rest.add(m);
    }
    if (focus == null) return rest.take(3).toList();
    return [focus, ...rest.take(2)];
  }

  /// 'MM.dd – MM.dd'
  String? get range {
    String md(String d) => '${d.substring(5, 7)}.${d.substring(8, 10)}';
    final a = firstDay, b = lastDay;
    if (a == null) return null;
    if (b == null || b == a) return md(a);
    return '${md(a)} – ${md(b)}';
  }

  /// 엽서가 많으면 처음·가운데·마지막을 고른다(여행 전체가 보이게)
  static List<T> pickCovers<T>(List<T> cards, [int n = maxCovers]) {
    if (cards.length <= n) return List.of(cards);
    return [for (var i = 0; i < n; i++) cards[(i * (cards.length - 1) / (n - 1)).round()]];
  }
}

/// 일정이 어느 나라에서 있었는지: 장소의 나라 → (여러 나라 여행이면) 장소 글자에 맞는 목적지 도시의 나라 → 대표 나라.
String? _itemCountry(Trip trip, TripItem it, MarkCatalog? cat) {
  final p = it.placeInfo;
  if (p?.countryCode?.isNotEmpty ?? false) return p!.countryCode!.toUpperCase();
  final cs = trip.countries;
  if (cs.length > 1 && cat != null) {
    final texts = [it.place, if (p != null) ...[p.name, p.address]];
    for (final c in cs) {
      if (cat.cityFor(c, texts) != null) return c;
    }
  }
  return trip.country?.toUpperCase();
}

/// 다녀온 나라. 값은 그 나라에서 처음 끝낸 일정의 날짜(여권 도장 날짜).
/// - 끝낸 일정이 하나라도 있으면 대표 나라(첫 목적지), 그리고 끝낸 일정의 장소 나라.
/// - 다른 목적지 나라는 그 나라에서 끝낸 일정이 있거나, 일정을 모두 끝냈으면(여행을 마쳤으면) 넣는다.
Map<String, String> visitedCountries(Trip trip, List<TripItem> items, [MarkCatalog? catalog]) {
  final cat = catalog ?? MarkCatalog.maybeInstance;
  final out = <String, String>{};
  void add(String? code, String day) {
    if (code == null || code.isEmpty) return;
    final c = code.toUpperCase();
    final old = out[c];
    if (old == null || day.compareTo(old) < 0) out[c] = day;
  }

  final done = items.where((e) => e.done).toList();
  for (final it in done) {
    add(trip.country, it.day);
    add(_itemCountry(trip, it, cat), it.day);
  }
  if (done.isNotEmpty && done.length == items.length) {
    final last = done.map((e) => e.day).reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
    for (final c in trip.countries) {
      if (!out.containsKey(c.toUpperCase())) add(c, last);
    }
  }
  return out;
}

/// 여권 도장: 끝낸 일정마다 그 나라에서 도시를 찾아 도장 키로 모은다.
/// 도시는 장소 이름·주소에서 찾고, 없으면 그 나라 목적지에 고른 도시, 그다음 여행 이름에서 찾는다. 그래도 없으면 나라 도장.
/// [visitedCountries]의 나라는 모두 도장 하나 이상으로 남는다(목적지에 고른 도시가 있으면 그 도시 도장).
Map<String, String> visitedSeals(Trip trip, List<TripItem> items, [MarkCatalog? catalog]) {
  final cat = catalog ?? MarkCatalog.maybeInstance;
  final out = <String, String>{};
  void add(String key, String day) {
    final old = out[key];
    if (old == null || day.compareTo(old) < 0) out[key] = day;
  }

  final tripCountries = trip.countries.map((c) => c.toUpperCase()).toSet();
  for (final it in items.where((e) => e.done)) {
    final p = it.placeInfo;
    final c = _itemCountry(trip, it, cat);
    if (c == null || c.isEmpty) continue;
    final city = cat?.cityFor(c, [it.place, if (p != null) ...[p.name, p.address]]) ??
        (tripCountries.contains(c) ? (_tripCity(trip, c, cat) ?? cat?.cityFor(c, [trip.title])) : null);
    add(city ?? c, it.day);
  }
  // 도장이 하나도 없는 다녀온 나라(장소가 모두 다른 나라였거나 여행을 마쳐 넣은 나라)
  visitedCountries(trip, items, cat).forEach((c, d) {
    if (!out.keys.any((k) => MarkCatalog.countryOf(k) == c)) add(_tripCity(trip, c, cat) ?? c, d);
  });
  return out;
}

/// [country] 목적지에 고른 도시(목록에 도장 그림이 있는 도시만)
String? _tripCity(Trip trip, String country, MarkCatalog? cat) {
  if (cat == null) return null;
  for (final d in trip.destinations) {
    final c = d.city;
    if (d.country.toUpperCase() == country && c != null && cat.cities.containsKey(c)) return c;
  }
  return null;
}

/// 재방문 우표: 여행 id → 같은 우표의 곳에 그 여행보다 먼저 간 횟수.
/// 여행 날짜(첫날) 순서로 세고, 날짜가 없는 계획은 뒤에 만든 순서로 붙는다.
/// 같은 우표의 곳은 우표 그림을 가진 도장 키([MarkCatalog.postageKey])로 본다.
Map<String, int> stampVisits(Iterable<TripSummary> trips, [MarkCatalog? catalog]) {
  final cat = catalog ?? MarkCatalog.maybeInstance;
  final out = <String, int>{};
  if (cat == null) return out;
  final l = trips.toList()
    ..sort((a, b) {
      final x = a.firstDay, y = b.firstDay;
      if (x != y) {
        if (x == null) return 1;
        if (y == null) return -1;
        return x.compareTo(y);
      }
      return a.trip.sortOrder.compareTo(b.trip.sortOrder);
    });
  final seen = <String, int>{};
  for (final s in l) {
    final k = cat.postageKey(s.trip.city ?? s.trip.country);
    if (k == null) continue;
    out[s.trip.id] = seen[k] ?? 0;
    seen[k] = (seen[k] ?? 0) + 1;
  }
  return out;
}

/// 홈의 여행 순서: 만든 순서(정렬값) 그대로. 시안처럼 먼저 만든 여행이 앞.
List<TripSummary> sortTrips(Iterable<TripSummary> trips) {
  final l = trips.toList();
  l.sort((a, b) => a.trip.sortOrder.compareTo(b.trip.sortOrder));
  return l;
}

/// 홈 화면: 모든 여행의 요약 목록. 여행 하나를 열면 그 여행의 [TripStore]를 만든다.
class HomeStore extends ChangeNotifier {
  HomeStore(this._repo, {this.files, SharedPreferences? prefs}) : _prefs = prefs {
    final raw = prefs?.getString(_focusKey);
    if (raw != null) {
      try {
        _focus.addAll((jsonDecode(raw) as Map).cast<String, String>());
      } catch (_) {}
    }
    // 다른 기기·친구가 고친 내용을 받으면 다시 읽는다
    _remote = _repo.remoteChanges.listen((_) => load());
  }

  final TripRepository _repo;
  StreamSubscription<Set<String>>? _remote;

  TripRepository get repo => _repo;

  @override
  void dispose() {
    _remote?.cancel();
    super.dispose();
  }

  final MediaFiles? files;

  List<TripSummary> trips = [];

  final SharedPreferences? _prefs;
  static const _focusKey = 'stamply.folderFocus.v1';

  /// 여행 id → 엽서 배경 여행에서 마지막으로 보던 사진 경로(폴더 첫 자리에 꽂힌다)
  final Map<String, String> _focus = {};

  static Future<HomeStore> open(TripRepository repo, {MediaFiles? files, SharedPreferences? prefs}) async {
    final s = HomeStore(repo, files: files, prefs: prefs);
    await s.load();
    return s;
  }

  /// 여행을 닫을 때: 배경이 엽서였다면 보던 사진을 기억하고, 아니면 잊는다.
  void setFocus(String tripId, String? path) {
    if (_focus[tripId] == path) return;
    if (path == null) {
      _focus.remove(tripId);
    } else {
      _focus[tripId] = path;
    }
    _prefs?.setString(_focusKey, jsonEncode(_focus));
  }

  Future<void> load() async {
    final list = <TripSummary>[];
    for (final t in await _repo.trips()) {
      list.add(TripSummary.of(t, await _repo.items(t.id), focus: _focus[t.id]));
    }
    final visits = stampVisits(list);
    for (final s in list) {
      s.stampVisit = visits[s.trip.id] ?? 0;
    }
    trips = sortTrips(list);
    notifyListeners();
  }

  int get postcardCount => trips.fold(0, (n, s) => n + s.postcardCount);

  /// 모든 여행에서 다녀온 나라 → 처음 다녀온 날, 날짜순
  Map<String, String> get visited {
    final out = <String, String>{};
    for (final s in trips) {
      s.visited.forEach((c, d) {
        final old = out[c];
        if (old == null || d.compareTo(old) < 0) out[c] = d;
      });
    }
    final keys = out.keys.toList()..sort((a, b) => out[a]!.compareTo(out[b]!));
    return {for (final k in keys) k: out[k]!};
  }

  /// 모든 여행의 여권 도장 → 처음 찍은 날, 날짜순
  Map<String, String> get seals {
    final out = <String, String>{};
    for (final s in trips) {
      s.seals.forEach((k, d) {
        final old = out[k];
        if (old == null || d.compareTo(old) < 0) out[k] = d;
      });
    }
    final keys = out.keys.toList()..sort((a, b) => out[a]!.compareTo(out[b]!));
    return {for (final k in keys) k: out[k]!};
  }

  /// 새 여행. 날짜는 일정을 넣으면 정해진다.
  Future<Trip> create({required String title, List<Destination> destinations = const [], String? startDay, String? endDay}) async {
    final order = trips.fold<int>(-1, (m, s) => s.trip.sortOrder > m ? s.trip.sortOrder : m) + 1;
    final trip = Trip(id: newId('t'), title: title.trim(), destinations: [...destinations], startDay: startDay, endDay: endDay, sortOrder: order);
    await _repo.saveTrip(trip);
    await load();
    return trip;
  }

  Future<void> saveTrip(Trip trip) async {
    await _repo.saveTrip(trip);
    await load();
  }

  /// 폴더 메뉴: 여행 이름 바꾸기. 빈 이름이면 그대로 둔다.
  Future<void> rename(String tripId, String title) async {
    final t = _trip(tripId);
    final name = title.trim();
    if (t == null || name.isEmpty || name == t.title) return;
    t.title = name;
    await saveTrip(t);
  }

  /// 폴더 메뉴: 목적지(나라·도시 목록) 바꾸기. 빈 목록이면 그대로 둔다.
  Future<void> setDestinations(String tripId, List<Destination> destinations) async {
    final t = _trip(tripId);
    if (t == null || destinations.isEmpty || listEquals(t.destinations, destinations)) return;
    t.destinations = [...destinations];
    await saveTrip(t);
  }

  /// 폴더 메뉴: 여행을 지운다(일정·엽서까지). 기기에 복사해 둔 사진·영상·우표 파일도 지운다.
  /// 함께 쓰는 여행이면 서버에서는 나가기가 된다([TripRepository.deleteTrip]).
  Future<void> delete(String tripId) async {
    final t = _trip(tripId);
    final paths = <String>[
      for (final it in await _repo.items(tripId))
        for (final m in it.card?.media ?? const <MediaItem>[])
          if (!m.isAsset) m.path,
      if (t?.stampPath != null) t!.stampPath!,
    ];
    await _repo.deleteTrip(tripId);
    _focus.remove(tripId);
    _prefs?.setString(_focusKey, jsonEncode(_focus));
    await load();
    final f = files;
    if (f != null) {
      for (final p in paths) {
        await f.delete(p).catchError((Object _) {});
      }
    }
  }

  Trip? _trip(String id) {
    for (final s in trips) {
      if (s.trip.id == id) return s.trip;
    }
    return null;
  }

  Future<TripStore> openTrip(String tripId) => TripStore.open(_repo, tripId: tripId, files: files);
}

class HomeScope extends InheritedNotifier<HomeStore> {
  const HomeScope({super.key, required HomeStore store, required super.child}) : super(notifier: store);
  static HomeStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<HomeScope>()!.notifier!;
  static HomeStore read(BuildContext context) => context.getInheritedWidgetOfExactType<HomeScope>()!.notifier!;
}
