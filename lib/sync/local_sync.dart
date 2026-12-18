import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/database.dart';
import '../models/models.dart';

/// 동기화가 기기 DB를 읽고 쓰는 부분.
///
/// 화면이 쓰는 [TripRepository]와 달리, 서버에서 받은 기록을 쓸 때는 수정 시각을 서버 값 그대로 두고
/// '보낼 변경'(sync_outbox)에도 넣지 않는다. 그래야 받은 것을 다시 올리는 일이 없다.
class LocalSync {
  LocalSync(this.db);
  final AppDatabase db;

  static const entityOrder = ['trip', 'item', 'postcard', 'theme'];

  // ── 시각 ───────────────────────────────────────────

  static String iso(DateTime d) => d.toUtc().toIso8601String();
  static DateTime parse(Object? v) => DateTime.parse(v as String);

  /// 기기 DB는 초 단위로 저장한다. 서버 값도 초 단위로 맞춰서 비교한다.
  static int sec(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;

  // ── 보낼 변경 ────────────────────────────────────────

  /// 보낼 변경, 여행 → 일정 → 엽서 → 꾸미기 순(서버의 참조 순서)
  Future<List<OutboxRow>> pending() async {
    final rows = await db.select(db.syncOutbox).get();
    rows.sort((a, b) {
      final c = entityOrder.indexOf(a.entity).compareTo(entityOrder.indexOf(b.entity));
      return c != 0 ? c : a.changedAt.compareTo(b.changedAt);
    });
    return rows;
  }

  /// 보낸 변경을 지운다. 보내는 사이에 또 바뀐 것(changedAt이 달라진 것)은 남긴다.
  Future<void> sent(Iterable<OutboxRow> rows) => db.transaction(() async {
        for (final r in rows) {
          await (db.delete(db.syncOutbox)..where((t) => t.entity.equals(r.entity) & t.key.equals(r.key) & t.changedAt.equals(r.changedAt))).go();
        }
      });

  Future<void> dropPending(String entity, String key) => (db.delete(db.syncOutbox)..where((t) => t.entity.equals(entity) & t.key.equals(key))).go();

  Future<OutboxRow?> _pendingOf(String entity, String key) => (db.select(db.syncOutbox)..where((t) => t.entity.equals(entity) & t.key.equals(key))).getSingleOrNull();

  /// 계정에 아직 안 올린 여행(ownerId가 없는 여행)의 기록을 모두 보낼 변경으로 넣는다
  Future<void> enqueueUnlinked() async {
    final now = DateTime.now();
    final trips = await (db.select(db.trips)..where((t) => t.ownerId.isNull())).get();
    for (final t in trips) {
      await enqueueTrip(t.id, now);
    }
  }

  Future<void> enqueueTrip(String tripId, [DateTime? at]) async {
    final now = at ?? DateTime.now();
    Future<void> put(String e, String k) => db.into(db.syncOutbox).insertOnConflictUpdate(SyncOutboxCompanion.insert(entity: e, key: k, tripId: tripId, changedAt: now));
    await put('trip', tripId);
    final items = await (db.select(db.tripItems)..where((t) => t.tripId.equals(tripId))).get();
    for (final i in items) {
      await put('item', i.id);
    }
    final ids = items.map((e) => e.id).toList();
    if (ids.isNotEmpty) {
      for (final p in await (db.select(db.postcards)..where((t) => t.itemId.isIn(ids))).get()) {
        await put('postcard', p.itemId);
      }
    }
    for (final th in await (db.select(db.tabThemes)..where((t) => t.tripId.equals(tripId))).get()) {
      await put('theme', '$tripId|${th.tab}');
    }
  }

  // ── 기기 기록 → 서버 행 ─────────────────────────────────

  Future<List<TripRow>> trips() => db.select(db.trips).get();

  Future<Map<String, dynamic>?> tripRow(String id) async {
    final r = await (db.select(db.trips)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (r == null) return null;
    return {
      'id': r.id,
      'owner_id': r.ownerId,
      'title': r.title,
      'start_day': r.startDay,
      'end_day': r.endDay,
      'sort_order': r.sortOrder,
      'country': r.country,
      'city': r.city,
      'destinations': r.destinations == null ? null : jsonDecode(r.destinations!),
      'stamp_path': r.stampPath,
      'deco': r.deco,
      'created_at': iso(r.createdAt),
      'updated_at': iso(r.updatedAt),
      'deleted_at': null,
    };
  }

  Future<Map<String, dynamic>?> itemRow(String id) async {
    final r = await (db.select(db.tripItems)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (r == null) return null;
    return {
      'id': r.id,
      'trip_id': r.tripId,
      'day': r.day,
      'time': r.time,
      'text': r.body,
      'place': r.place,
      'place_id': r.placeId,
      'place_lat': r.placeLat,
      'place_lng': r.placeLng,
      'place_country': r.placeCountry,
      'place_address': r.placeAddress,
      'memo': r.memo,
      'done': r.done,
      'sort_order': r.sortOrder,
      'updated_at': iso(r.updatedAt),
      'deleted_at': null,
    };
  }

  Future<Map<String, dynamic>?> postcardRow(String itemId) async {
    final r = await (db.select(db.postcards)..where((t) => t.itemId.equals(itemId))).getSingleOrNull();
    if (r == null) return null;
    final item = await (db.select(db.tripItems)..where((t) => t.id.equals(itemId))).getSingle();
    final media = await (db.select(db.mediaItems)
          ..where((t) => t.itemId.equals(itemId))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    return {
      'item_id': r.itemId,
      'trip_id': item.tripId,
      'memo': r.memo,
      'layers': r.layers,
      'media': [for (final m in media) MediaItem(path: m.path, kind: m.kind, aspect: m.aspect, isAsset: m.isAsset).toJson()],
      'updated_at': iso(r.updatedAt),
      'deleted_at': null,
    };
  }

  Future<Map<String, dynamic>?> themeRow(String key) async {
    final (tripId, tab) = splitThemeKey(key);
    final r = await (db.select(db.tabThemes)..where((t) => t.tripId.equals(tripId) & t.tab.equals(tab))).getSingleOrNull();
    if (r == null) return null;
    return {
      'trip_id': r.tripId,
      'tab': r.tab,
      'data': {
        'accent': r.accent,
        'mode': r.mode.name,
        'color': r.color,
        'imagePath': r.imagePath,
        'blur': r.blur,
        'imageDark': r.imageDark,
        'extra': r.extra,
      },
      'updated_at': iso(r.updatedAt),
      'deleted_at': null,
    };
  }

  static (String, String) splitThemeKey(String key) {
    final i = key.lastIndexOf('|');
    return (key.substring(0, i), key.substring(i + 1));
  }

  Future<void> setOwner(String tripId, String ownerId) => (db.update(db.trips)..where((t) => t.id.equals(tripId))).write(TripsCompanion(ownerId: Value(ownerId)));

  // ── 서버 행 → 기기 기록 (마지막 수정 우선) ──────────────────

  /// 받은 행을 쓸지: 기기에 아직 안 보낸 변경이 있으면 서버 쪽이 더 새것일 때만 쓰고(그 변경은 버린다),
  /// 없으면 기기 기록보다 오래되지 않았을 때 쓴다(같은 시각이면 서버를 따른다: 모든 기기가 같은 값으로 모인다).
  Future<bool> _wins(String entity, String key, DateTime remote, DateTime? local) async {
    final p = await _pendingOf(entity, key);
    if (p != null) {
      if (sec(remote) <= sec(p.changedAt)) return false;
      await dropPending(entity, key);
      return true;
    }
    return local == null || sec(remote) >= sec(local);
  }

  /// 서버 행의 목적지 목록(jsonb 목록 또는 JSON 글자)을 기기 칸 값으로. 없으면 country·city 칸으로 하나.
  static String? _destinations(Map<String, dynamic> r) {
    final v = r['destinations'];
    final raw = v == null ? null : (v is String ? v : jsonEncode(v));
    return Destination.encodeList(Destination.decodeList(raw, country: r['country'] as String?, city: r['city'] as String?));
  }

  /// 받은 여행을 쓴다. 썼으면 true.
  Future<bool> applyTrip(Map<String, dynamic> r) async {
    final id = r['id'] as String;
    final at = parse(r['updated_at']);
    final old = await (db.select(db.trips)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (!await _wins('trip', id, at, old?.updatedAt)) {
      // 주인 정보만은 늘 서버를 따른다
      if (old != null && old.ownerId == null) await setOwner(id, r['owner_id'] as String);
      return false;
    }
    if (r['deleted_at'] != null) {
      await deleteTrip(id);
      return true;
    }
    await db.into(db.trips).insertOnConflictUpdate(TripsCompanion.insert(
          id: id,
          title: r['title'] as String? ?? '',
          startDay: Value(r['start_day'] as String?),
          endDay: Value(r['end_day'] as String?),
          sortOrder: Value((r['sort_order'] as num?)?.toInt() ?? 0),
          country: Value(r['country'] as String?),
          city: Value(r['city'] as String?),
          destinations: Value(_destinations(r)),
          stampPath: Value(r['stamp_path'] as String?),
          deco: Value(r['deco'] as String?),
          ownerId: Value(r['owner_id'] as String?),
          createdAt: old?.createdAt ?? (r['created_at'] == null ? at : parse(r['created_at'])),
          updatedAt: at,
        ));
    return true;
  }

  Future<bool> applyItem(Map<String, dynamic> r) async {
    final id = r['id'] as String;
    final at = parse(r['updated_at']);
    final old = await (db.select(db.tripItems)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (!await _wins('item', id, at, old?.updatedAt)) return false;
    if (r['deleted_at'] != null) {
      if (old == null) return false;
      await (db.delete(db.tripItems)..where((t) => t.id.equals(id))).go();
      return true;
    }
    if (!await _hasTrip(r['trip_id'] as String)) return false;
    await db.into(db.tripItems).insertOnConflictUpdate(TripItemsCompanion.insert(
          id: id,
          tripId: r['trip_id'] as String,
          day: r['day'] as String? ?? '',
          time: Value(r['time'] as String? ?? ''),
          body: r['text'] as String? ?? '',
          place: Value(r['place'] as String? ?? ''),
          placeId: Value(r['place_id'] as String?),
          placeLat: Value((r['place_lat'] as num?)?.toDouble()),
          placeLng: Value((r['place_lng'] as num?)?.toDouble()),
          placeCountry: Value(r['place_country'] as String?),
          placeAddress: Value(r['place_address'] as String?),
          memo: Value(r['memo'] as String? ?? ''),
          done: Value(r['done'] as bool? ?? false),
          sortOrder: Value((r['sort_order'] as num?)?.toInt() ?? 0),
          updatedAt: at,
        ));
    return true;
  }

  Future<bool> applyPostcard(Map<String, dynamic> r) async {
    final id = r['item_id'] as String;
    final at = parse(r['updated_at']);
    final old = await (db.select(db.postcards)..where((t) => t.itemId.equals(id))).getSingleOrNull();
    if (!await _wins('postcard', id, at, old?.updatedAt)) return false;
    if (r['deleted_at'] != null) {
      if (old == null) return false;
      await (db.delete(db.postcards)..where((t) => t.itemId.equals(id))).go();
      return true;
    }
    // 일정이 아직 없으면(같은 묶음에서 일정이 지워졌으면) 건너뛴다
    if (await (db.select(db.tripItems)..where((t) => t.id.equals(id))).getSingleOrNull() == null) return false;
    final media = [for (final m in (r['media'] as List? ?? const [])) MediaItem.fromJson(Map<String, dynamic>.from(m as Map))];
    await db.transaction(() async {
      await db.into(db.postcards).insertOnConflictUpdate(PostcardsCompanion.insert(
            itemId: id,
            memo: Value(r['memo'] as String? ?? ''),
            layers: Value(r['layers'] as String?),
            updatedAt: at,
          ));
      await (db.delete(db.mediaItems)..where((t) => t.itemId.equals(id))).go();
      for (var i = 0; i < media.length; i++) {
        final m = media[i];
        await db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
              id: '$id#$i',
              itemId: id,
              position: i,
              path: m.path,
              kind: m.kind,
              aspect: m.aspect,
              isAsset: Value(m.isAsset),
              updatedAt: at,
            ));
      }
    });
    return true;
  }

  Future<bool> applyTheme(Map<String, dynamic> r) async {
    final tripId = r['trip_id'] as String, tab = r['tab'] as String;
    final at = parse(r['updated_at']);
    final old = await (db.select(db.tabThemes)..where((t) => t.tripId.equals(tripId) & t.tab.equals(tab))).getSingleOrNull();
    if (!await _wins('theme', '$tripId|$tab', at, old?.updatedAt)) return false;
    if (r['deleted_at'] != null) {
      await (db.delete(db.tabThemes)..where((t) => t.tripId.equals(tripId) & t.tab.equals(tab))).go();
      return old != null;
    }
    if (!await _hasTrip(tripId)) return false;
    final d = Map<String, dynamic>.from(r['data'] as Map);
    await db.into(db.tabThemes).insertOnConflictUpdate(TabThemesCompanion.insert(
          tripId: tripId,
          tab: tab,
          accent: Value((d['accent'] as num?)?.toInt()),
          mode: BgMode.values.asNameMap()[d['mode']] ?? BgMode.none,
          color: (d['color'] as num?)?.toInt() ?? 0xFFF2F2F5,
          imagePath: Value(d['imagePath'] as String?),
          blur: Value((d['blur'] as num?)?.toDouble() ?? 0),
          imageDark: Value(d['imageDark'] as bool? ?? false),
          extra: Value(d['extra'] as String?),
          updatedAt: at,
        ));
    return true;
  }

  Future<bool> _hasTrip(String id) async => await (db.select(db.trips)..where((t) => t.id.equals(id))).getSingleOrNull() != null;

  /// 여행을 기기에서만 지운다(서버에 알리지 않음)
  Future<void> deleteTrip(String id) => db.transaction(() async {
        await (db.delete(db.trips)..where((t) => t.id.equals(id))).go();
        await (db.delete(db.syncOutbox)..where((t) => t.tripId.equals(id))).go();
      });

  /// 다른 계정의 여행을 이 기기의 새 여행으로 떼어 낸다(새 id, 주인 없음). 새 id를 돌려준다.
  /// 그 계정에서 로그아웃한 뒤 다른 계정으로 합칠 때, 같은 id가 서버에서 부딪히지 않게 한다.
  Future<String> forkTrip(String tripId, String Function(String prefix) newId) async {
    final nt = newId('t');
    await db.transaction(() async {
      final t = await (db.select(db.trips)..where((x) => x.id.equals(tripId))).getSingle();
      await db.into(db.trips).insert(t.copyWith(id: nt, ownerId: const Value(null), updatedAt: DateTime.now()));
      final items = await (db.select(db.tripItems)..where((x) => x.tripId.equals(tripId))).get();
      final ids = {for (final i in items) i.id: newId('i')};
      for (final i in items) {
        await db.into(db.tripItems).insert(i.copyWith(id: ids[i.id], tripId: nt));
      }
      if (ids.isNotEmpty) {
        for (final p in await (db.select(db.postcards)..where((x) => x.itemId.isIn(ids.keys))).get()) {
          await db.into(db.postcards).insert(p.copyWith(itemId: ids[p.itemId]));
        }
        for (final m in await (db.select(db.mediaItems)..where((x) => x.itemId.isIn(ids.keys))).get()) {
          await db.into(db.mediaItems).insert(m.copyWith(id: '${ids[m.itemId]}#${m.position}', itemId: ids[m.itemId]));
        }
      }
      for (final th in await (db.select(db.tabThemes)..where((x) => x.tripId.equals(tripId))).get()) {
        await db.into(db.tabThemes).insert(th.copyWith(tripId: nt));
      }
      await deleteTrip(tripId);
    });
    await enqueueTrip(nt);
    return nt;
  }

  // ── 기록 ───────────────────────────────────────────

  Future<String?> meta(String key) async => (await (db.select(db.syncMeta)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;
  Future<void> setMeta(String key, String value) => db.into(db.syncMeta).insertOnConflictUpdate(SyncMetaCompanion.insert(key: key, value: value));

  Future<Set<String>> metaSet(String key) async {
    final v = await meta(key);
    return v == null ? {} : {for (final x in jsonDecode(v) as List) x as String};
  }

  Future<void> setMetaSet(String key, Set<String> v) => setMeta(key, jsonEncode(v.toList()..sort()));

  Future<bool> isUploaded(String object) async => await (db.select(db.syncedFiles)..where((t) => t.path.equals(object))).getSingleOrNull() != null;
  Future<void> markUploaded(String object) => db.into(db.syncedFiles).insertOnConflictUpdate(SyncedFilesCompanion.insert(path: object));
  Future<void> unmarkUploaded(String object) => (db.delete(db.syncedFiles)..where((t) => t.path.equals(object))).go();

  /// 로그아웃할 때: 받은 시각·올린 파일 기록을 비운다(다음 로그인 때 처음부터 다시 맞춘다)
  Future<void> resetMeta() async {
    await db.delete(db.syncMeta).go();
    await db.delete(db.syncedFiles).go();
  }

  /// 계정에 올린 여행을 기기에서 모두 지운다(로그아웃하며 기기 데이터를 지울 때). 지운 여행 id를 돌려준다.
  Future<Set<String>> deleteLinked() async {
    final ids = {for (final t in await (db.select(db.trips)..where((t) => t.ownerId.isNotNull())).get()) t.id};
    for (final id in ids) {
      await deleteTrip(id);
    }
    return ids;
  }

  /// 계정에 안 올린 여행을 기기에서 지운다('서버 데이터 내려받기'를 고를 때). 지운 여행 id를 돌려준다.
  Future<Set<String>> deleteUnlinked() async {
    final ids = {for (final t in await (db.select(db.trips)..where((t) => t.ownerId.isNull())).get()) t.id};
    for (final id in ids) {
      await deleteTrip(id);
    }
    // 지운 여행의 '삭제' 기록도 보내지 않는다(서버에 없던 여행)
    await (db.delete(db.syncOutbox)..where((t) => t.tripId.isIn(ids))).go();
    return ids;
  }

  /// 처음 설치 때 넣은 예시 여행 중, 계정 데이터를 받을 때 기기에서 치워도 되는 것.
  /// 계정에 같은 id가 있거나(앱을 지웠다 다시 깔면 예시 여행이 새로 들어간다) 넣은 뒤 손대지 않은 것.
  /// 그대로 합치면 새로 넣은 예시가 계정에 있던(고친) 예시 여행을 덮어쓴다.
  Future<Set<String>> disposableSamples(Set<String> sampleIds, Set<String> cloudTrips) async {
    final out = <String>{};
    for (final t in await (db.select(db.trips)..where((t) => t.ownerId.isNull() & t.id.isIn(sampleIds))).get()) {
      if (cloudTrips.contains(t.id) || await _untouched(t)) out.add(t.id);
    }
    return out;
  }

  /// 여행을 만든 뒤 일정·엽서·꾸미기가 한 번도 바뀌지 않았는지(만든 때로부터 1분 안의 기록만 있다)
  Future<bool> _untouched(TripRow t) async {
    final limit = t.createdAt.add(const Duration(minutes: 1));
    if (t.updatedAt.isAfter(limit)) return false;
    final items = await (db.select(db.tripItems)..where((x) => x.tripId.equals(t.id))).get();
    if (items.any((i) => i.updatedAt.isAfter(limit))) return false;
    final ids = [for (final i in items) i.id];
    if (ids.isNotEmpty) {
      if ((await (db.select(db.postcards)..where((x) => x.itemId.isIn(ids))).get()).any((p) => p.updatedAt.isAfter(limit))) return false;
      if ((await (db.select(db.mediaItems)..where((x) => x.itemId.isIn(ids))).get()).any((m) => m.updatedAt.isAfter(limit))) return false;
    }
    return !(await (db.select(db.tabThemes)..where((x) => x.tripId.equals(t.id))).get()).any((th) => th.updatedAt.isAfter(limit));
  }

  /// 여행들을 기기에서만 지운다(서버에 알리지 않음)
  Future<void> dropTrips(Set<String> ids) async {
    for (final id in ids) {
      await deleteTrip(id);
    }
  }

  /// 계정에 안 올린 여행이 있는지(예시 여행만 있고 손대지 않았으면 [ignore]로 뺀다)
  Future<bool> hasUnlinked({Set<String> ignore = const {}}) async => (await (db.select(db.trips)..where((t) => t.ownerId.isNull())).get()).any((t) => !ignore.contains(t.id));
}
