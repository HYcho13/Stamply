import 'dart:async';

import 'package:flutter/widgets.dart';

import '../l10n/lang.dart';
import '../data/trip_repository.dart';
import '../models/models.dart';
import '../services/media_files.dart';

enum TripTab { schedule, collage, postcards, settings }

/// 지금 연 여행 하나의 일정, 엽서, 탭별 꾸미기.
///
/// 화면은 메모리에 든 목록을 바로 읽고, 바뀐 내용은 DB(Drift)에 순서대로 써 둔다.
/// 쓰기는 기다리지 않아도 되지만, 테스트나 앱 종료 전에는 [flush]로 끝날 때까지 기다릴 수 있다.
class TripStore extends ChangeNotifier {
  TripStore(this._repo, this.trip, {MediaFiles? files}) : _files = files {
    // 함께 쓰는 친구나 다른 기기에서 이 여행을 고치면, 저장 대기열을 비운 뒤 다시 읽는다
    _remote = _repo.remoteChanges.listen((ids) {
      if (ids.contains(trip.id)) _write(_reload);
    });
  }

  StreamSubscription<Set<String>>? _remote;

  bool _disposed = false;

  Future<void> _reload() async {
    if (_disposed) return;
    final t = (await _repo.trips()).where((x) => x.id == trip.id).firstOrNull;
    if (t != null) {
      trip
        ..title = t.title
        ..startDay = t.startDay
        ..endDay = t.endDay
        ..destinations = t.destinations
        ..stampPath = t.stampPath
        ..deco = t.deco
        ..ownerId = t.ownerId;
    }
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    _remote?.cancel();
    super.dispose();
  }

  final TripRepository _repo;
  final MediaFiles? _files;
  final Trip trip;

  String get title => trip.title;
  List<TripItem> items = [];

  /// 엽서 배경(BgMode.cards)에 깔리는 사진: 스케줄에서는 고른 일정의 첫 사진, 엽서 탭에서는 앞에 온 엽서 사진
  final focusMedia = ValueNotifier<MediaItem?>(null);
  final Map<TripTab, TabTheme> themes = {
    TripTab.schedule: TabTheme(),
    TripTab.collage: TabTheme(),
    TripTab.postcards: TabTheme(),
  };

  /// [tripId] 여행을 연다. 없으면 목록의 첫 여행, 여행이 하나도 없으면 새로 만든다.
  static Future<TripStore> open(TripRepository repo, {String? tripId, MediaFiles? files}) async {
    final trips = await repo.trips();
    var trip = trips.where((t) => t.id == tripId).firstOrNull ?? trips.firstOrNull;
    if (trip == null) {
      trip = Trip(id: newId('t'), title: tr('새 여행', 'New trip'));
      await repo.saveTrip(trip);
    }
    final store = TripStore(repo, trip, files: files);
    await store.load();
    return store;
  }

  Future<void> load() async {
    items = await _repo.items(trip.id);
    final saved = await _repo.themes(trip.id);
    for (final tab in themes.keys) {
      themes[tab] = saved[tab.name] ?? TabTheme();
    }
    notifyListeners();
  }

  // ── DB 쓰기: 순서가 섞이지 않게 한 줄로 세운다 ──────────────────

  Future<void> _queue = Future.value();

  void _write(Future<void> Function() task) {
    _queue = _queue.then((_) => task()).catchError((Object e, StackTrace s) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: s, library: 'stamply', context: ErrorDescription('여행 저장 중')));
    });
  }

  /// 지금까지 요청한 저장이 모두 끝날 때까지 기다린다
  Future<void> flush() => _queue;

  // ── 일정 ───────────────────────────────────────────

  void add(TripItem item) {
    item.order = items.fold<int>(0, (m, e) => e.order > m ? e.order : m) + 1;
    items.add(item);
    _write(() => _repo.saveItem(item));
    notifyListeners();
  }

  /// 일정의 필드를 바꾼 뒤 부른다(엽서·사진 포함 통째로 저장)
  void update(TripItem item) {
    _write(() => _repo.saveItem(item));
    notifyListeners();
  }

  void remove(TripItem item) {
    items.remove(item);
    final files = [for (final m in item.card?.media ?? const <MediaItem>[]) if (!m.isAsset) m.path];
    _write(() async {
      await _repo.deleteItem(item.id);
      for (final f in files) {
        await _files?.delete(f);
      }
    });
    notifyListeners();
  }

  /// 앱이 관리하는 사진·영상 파일을 지운다(저장 순서 뒤에)
  void deleteFile(String path) => _write(() async => _files?.delete(path));

  /// 일정이 있는 날짜만 날짜 탭에 나온다.
  List<String> get days => (items.map((e) => e.day).toSet().toList()..sort());

  /// 하루 일정, 시간순. 시간이 없는 일정은 그날 맨 뒤.
  /// 지도에서 장소를 고를 때 처음 보여줄 곳: 같은 날의 다른 장소, 없으면 이 여행에서 가장 가까운 날의 장소
  Place? nearPlace(String day, {String? exceptId}) {
    final withPlace = items.where((i) => i.id != exceptId && i.placeInfo != null).toList();
    if (withPlace.isEmpty) return null;
    final d0 = DateTime.tryParse(day);
    int gap(TripItem i) => d0 == null ? 0 : (DateTime.tryParse(i.day)?.difference(d0).inDays.abs() ?? 9999);
    withPlace.sort((a, b) => gap(a).compareTo(gap(b)));
    return withPlace.first.placeInfo;
  }

  List<TripItem> itemsOf(String day) {
    final l = items.where((e) => e.day == day).toList();
    l.sort((a, b) {
      final ta = a.time.isEmpty ? '99:99' : a.time, tb = b.time.isEmpty ? '99:99' : b.time;
      final c = ta.compareTo(tb);
      return c != 0 ? c : a.order.compareTo(b.order);
    });
    return l;
  }

  /// 엽서가 있는 일정, 날짜·시간순
  List<TripItem> get cards => sortedCards(items);

  /// 여행 전에는 첫날, 여행 중에는 오늘, 여행 후에는 마지막 날.
  /// 일정이 하나도 없으면 여행 기간의 첫날(여행 중이면 오늘), 기간도 없으면 오늘.
  String startDay(DateTime now) {
    final d = days;
    final today = dayKey(now);
    if (d.isEmpty) {
      final s = trip.startDay, e = trip.endDay;
      if (s == null) return today;
      if (e != null && today.compareTo(s) >= 0 && today.compareTo(e) <= 0) return today;
      return s;
    }
    if (today.compareTo(d.first) < 0) return d.first;
    if (today.compareTo(d.last) > 0) return d.last;
    return d.firstWhere((x) => x.compareTo(today) >= 0, orElse: () => d.last);
  }

  /// 그날 처음 보여줄 일정: 아직 끝내지 않은 첫 일정
  int startIndex(String day) {
    final l = itemsOf(day);
    final i = l.indexWhere((e) => !e.done);
    return i < 0 ? (l.isEmpty ? 0 : l.length - 1) : i;
  }

  // ── 여행 정보(콜라주 꾸미기) ─────────────────────────

  /// 콜라주 꾸미기 JSON 저장. 화면은 이미 바뀌어 있으므로 알리지 않는다.
  void saveDeco(String json) {
    trip.deco = json;
    _write(() => _repo.saveTrip(trip));
  }

  // ── 꾸미기 ──────────────────────────────────────────

  void setTheme(TripTab tab, TabTheme t) {
    final old = themes[tab]?.imagePath;
    themes[tab] = t;
    // 다른 탭이 같이 쓰지 않는 예전 배경 사진은 지운다
    final orphan = old != null && old != t.imagePath && !themes.values.any((x) => x.imagePath == old);
    _write(() async {
      await _repo.saveTheme(trip.id, tab.name, t);
      if (orphan) await _files?.delete(old);
    });
    notifyListeners();
  }
}

/// 'yyyy-MM-dd'
String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// 엽서가 있는 일정, 날짜·시간순(시간이 없으면 그날 맨 뒤)
List<TripItem> sortedCards(Iterable<TripItem> items) {
  final l = items.where((e) => e.hasCard).toList();
  l.sort((a, b) => ('${a.day}${a.time.isEmpty ? '99' : a.time}').compareTo('${b.day}${b.time.isEmpty ? '99' : b.time}'));
  return l;
}

class TripScope extends InheritedNotifier<TripStore> {
  const TripScope({super.key, required TripStore store, required super.child}) : super(notifier: store);
  static TripStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TripScope>()!.notifier!;
  static TripStore read(BuildContext context) => context.getInheritedWidgetOfExactType<TripScope>()!.notifier!;
  static TripStore? maybeRead(BuildContext context) => context.getInheritedWidgetOfExactType<TripScope>()?.notifier;
}
