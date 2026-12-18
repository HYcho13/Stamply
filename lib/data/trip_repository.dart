import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:drift/drift.dart';

import '../models/models.dart';
import 'database.dart';

/// 화면 모델(Trip, TripItem, Postcard, MediaItem, TabTheme)과 DB 행 사이를 옮긴다.
class TripRepository {
  TripRepository(this.db, {DateTime Function()? clock}) : _now = clock ?? DateTime.now;
  final AppDatabase db;
  final DateTime Function() _now;

  final _changes = StreamController<String>.broadcast();
  final _remote = StreamController<Set<String>>.broadcast();

  /// 이 기기에서 기록이 바뀔 때마다 그 여행 id가 흐른다(자동 동기화가 듣는다)
  Stream<String> get localChanges => _changes.stream;

  /// 서버에서 받은 변경을 DB에 쓴 뒤 바뀐 여행 id들이 흐른다(열린 화면이 다시 읽는다)
  Stream<Set<String>> get remoteChanges => _remote.stream;
  void notifyRemote(Set<String> tripIds) {
    if (tripIds.isNotEmpty) _remote.add(tripIds);
  }

  /// 서버로 보낼 변경 목록에 넣는다. 로그인 전에도 쌓아 두었다가 처음 연동할 때 보낸다.
  Future<void> _mark(String entity, String key, String tripId, {bool deleted = false}) async {
    await db.into(db.syncOutbox).insertOnConflictUpdate(SyncOutboxCompanion.insert(entity: entity, key: key, tripId: tripId, deleted: Value(deleted), changedAt: _now()));
  }

  void _changed(String tripId) {
    if (!_changes.isClosed) _changes.add(tripId);
  }

  // ── 여행 ──────────────────────────────────────────────

  Future<List<Trip>> trips() async {
    final rows = await (db.select(db.trips)..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.createdAt)])).get();
    return [
      for (final r in rows) Trip(id: r.id, title: r.title, startDay: r.startDay, endDay: r.endDay, sortOrder: r.sortOrder, destinations: Destination.decodeList(r.destinations, country: r.country, city: r.city), stampPath: r.stampPath, deco: r.deco, ownerId: r.ownerId)
    ];
  }

  Future<void> saveTrip(Trip trip) async {
    final now = _now();
    await db.transaction(() async {
      await db.into(db.trips).insert(
            TripsCompanion.insert(
              id: trip.id,
              title: trip.title,
              startDay: Value(trip.startDay),
              endDay: Value(trip.endDay),
              sortOrder: Value(trip.sortOrder),
              country: Value(trip.country),
              city: Value(trip.city),
              destinations: Value(Destination.encodeList(trip.destinations)),
              stampPath: Value(trip.stampPath),
              deco: Value(trip.deco),
              ownerId: Value(trip.ownerId),
              createdAt: now,
              updatedAt: now,
            ),
            // 이미 있으면 createdAt은 두고 나머지만 바꾼다
            onConflict: DoUpdate((old) => TripsCompanion(
                  title: Value(trip.title),
                  startDay: Value(trip.startDay),
                  endDay: Value(trip.endDay),
                  sortOrder: Value(trip.sortOrder),
                  country: Value(trip.country),
                  city: Value(trip.city),
                  destinations: Value(Destination.encodeList(trip.destinations)),
                  stampPath: Value(trip.stampPath),
                  deco: Value(trip.deco),
                  updatedAt: Value(now),
                )),
          );
      await _mark('trip', trip.id, trip.id);
    });
    _changed(trip.id);
  }

  /// 여행을 지운다. 함께 쓰는 여행이면 서버에서는 '나가기'가 된다.
  Future<void> deleteTrip(String tripId) async {
    await db.transaction(() async {
      await (db.delete(db.trips)..where((t) => t.id.equals(tripId))).go();
      // 여행 안의 보낼 변경은 의미가 없어진다
      await (db.delete(db.syncOutbox)..where((t) => t.tripId.equals(tripId))).go();
      await _mark('trip', tripId, tripId, deleted: true);
    });
    _changed(tripId);
  }

  // ── 일정·엽서·사진 ──────────────────────────────────────

  /// 여행의 모든 일정을 엽서·사진까지 채워서 읽는다
  Future<List<TripItem>> items(String tripId) async {
    final rows = await (db.select(db.tripItems)..where((t) => t.tripId.equals(tripId))).get();
    if (rows.isEmpty) return [];
    final ids = rows.map((r) => r.id).toList();
    final cards = {for (final c in await (db.select(db.postcards)..where((t) => t.itemId.isIn(ids))).get()) c.itemId: c};
    final media = <String, List<MediaItem>>{};
    final mediaRows = await (db.select(db.mediaItems)
          ..where((t) => t.itemId.isIn(ids))
          ..orderBy([(t) => OrderingTerm.asc(t.position)]))
        .get();
    for (final m in mediaRows) {
      (media[m.itemId] ??= []).add(MediaItem(path: m.path, kind: m.kind, aspect: m.aspect, isAsset: m.isAsset));
    }
    return [
      for (final r in rows)
        TripItem(
          id: r.id,
          tripId: r.tripId,
          day: r.day,
          time: r.time,
          text: r.body,
          place: r.place,
          placeInfo: r.placeId == null || r.placeLat == null || r.placeLng == null
              ? null
              : Place(name: r.place, placeId: r.placeId!, lat: r.placeLat!, lng: r.placeLng!, countryCode: r.placeCountry, address: r.placeAddress ?? ''),
          memo: r.memo,
          done: r.done,
          order: r.sortOrder,
          card: cards[r.id] == null
              ? null
              : Postcard(
                  memo: cards[r.id]!.memo,
                  media: media[r.id] ?? [],
                  layers: cards[r.id]!.layers == null ? null : PostcardLayer.listFromJson(jsonDecode(cards[r.id]!.layers!) as List),
                ),
        ),
    ];
  }

  /// 일정 하나를 엽서·사진까지 통째로 저장한다(있으면 덮어씀)
  Future<void> saveItem(TripItem item) async {
    await db.transaction(() => _saveItem(item, _now()));
    _changed(item.tripId);
  }

  /// 여러 일정을 한 트랜잭션으로 저장한다(예시 데이터, 이전 데이터 옮기기)
  Future<void> saveItems(Iterable<TripItem> items) async {
    await db.transaction(() async {
      final now = _now();
      for (final it in items) {
        await _saveItem(it, now);
      }
    });
    for (final t in {for (final it in items) it.tripId}) {
      _changed(t);
    }
  }

  Future<void> _saveItem(TripItem item, DateTime now) async {
    await db.into(db.tripItems).insertOnConflictUpdate(TripItemsCompanion.insert(
          id: item.id,
          tripId: item.tripId,
          day: item.day,
          time: Value(item.time),
          body: item.text,
          place: Value(item.place),
          placeId: Value(item.placeInfo?.placeId),
          placeLat: Value(item.placeInfo?.lat),
          placeLng: Value(item.placeInfo?.lng),
          placeCountry: Value(item.placeInfo?.countryCode),
          placeAddress: Value(item.placeInfo?.address),
          memo: Value(item.memo),
          done: Value(item.done),
          sortOrder: Value(item.order),
          updatedAt: now,
        ));
    await _mark('item', item.id, item.tripId);
    final card = item.card;
    if (card == null) {
      // 엽서를 지우면 사진 행도 함께 지워진다(cascade)
      final n = await (db.delete(db.postcards)..where((t) => t.itemId.equals(item.id))).go();
      if (n > 0) await _mark('postcard', item.id, item.tripId, deleted: true);
      return;
    }
    await _mark('postcard', item.id, item.tripId);
    await db.into(db.postcards).insertOnConflictUpdate(PostcardsCompanion.insert(
          itemId: item.id,
          memo: Value(card.memo),
          layers: Value(card.layers == null ? null : jsonEncode(PostcardLayer.listToJson(card.layers!))),
          updatedAt: now,
        ));
    await (db.delete(db.mediaItems)..where((t) => t.itemId.equals(item.id))).go();
    for (var i = 0; i < card.media.length; i++) {
      final m = card.media[i];
      await db.into(db.mediaItems).insert(MediaItemsCompanion.insert(
            id: '${item.id}#$i',
            itemId: item.id,
            position: i,
            path: m.path,
            kind: m.kind,
            aspect: m.aspect,
            isAsset: Value(m.isAsset),
            updatedAt: now,
          ));
    }
  }

  Future<void> deleteItem(String itemId) async {
    final row = await (db.select(db.tripItems)..where((t) => t.id.equals(itemId))).getSingleOrNull();
    if (row == null) return;
    await db.transaction(() async {
      await (db.delete(db.tripItems)..where((t) => t.id.equals(itemId))).go();
      await (db.delete(db.syncOutbox)..where((t) => t.entity.equals('postcard') & t.key.equals(itemId))).go();
      await _mark('item', itemId, row.tripId, deleted: true);
    });
    _changed(row.tripId);
  }

  // ── 탭 꾸미기 ─────────────────────────────────────────

  /// 저장된 탭만 들어 있다. 없는 탭은 기본 꾸미기를 쓴다.
  Future<Map<String, TabTheme>> themes(String tripId) async {
    final rows = await (db.select(db.tabThemes)..where((t) => t.tripId.equals(tripId))).get();
    return {
      for (final r in rows)
        r.tab: TabTheme(
          accent: r.accent == null ? null : Color(r.accent!),
          mode: r.mode,
          color: Color(r.color),
          imagePath: r.imagePath,
          blur: r.blur,
          imageDark: r.imageDark,
        )..applyExtra(r.extra == null ? const {} : jsonDecode(r.extra!) as Map<String, dynamic>),
    };
  }

  Future<void> saveTheme(String tripId, String tab, TabTheme t) async {
    await db.transaction(() async {
      await _saveTheme(tripId, tab, t);
      await _mark('theme', '$tripId|$tab', tripId);
    });
    _changed(tripId);
  }

  Future<void> _saveTheme(String tripId, String tab, TabTheme t) => db.into(db.tabThemes).insertOnConflictUpdate(TabThemesCompanion.insert(
        tripId: tripId,
        tab: tab,
        accent: Value(t.accent?.toARGB32()),
        mode: t.mode,
        color: t.color.toARGB32(),
        imagePath: Value(t.imagePath),
        blur: Value(t.blur),
        imageDark: Value(t.imageDark),
        extra: Value(jsonEncode(t.extraJson())),
        updatedAt: _now(),
      ));
}
