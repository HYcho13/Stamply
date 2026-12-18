import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/database.dart';
import '../services/media_files.dart';
import '../services/metadata_strip.dart';
import 'local_sync.dart';
import 'remote.dart';

/// 한 번 맞춘 결과
class SyncReport {
  SyncReport({this.pushed = 0, this.pulled = 0, Set<String>? changedTrips, this.files = 0}) : changedTrips = changedTrips ?? {};
  int pushed, pulled, files;

  /// 서버에서 받은 변경으로 바뀐 여행(열린 화면이 다시 읽는다)
  final Set<String> changedTrips;
}

/// 기기 DB와 서버를 맞춘다: 보낼 변경을 올리고(push), 서버에서 바뀐 것을 받는다(pull).
///
/// * 기기가 원본이다. 서버에 닿지 않아도 앱은 그대로 쓰이고, 보낼 변경은 쌓여 있다가 다음에 올라간다.
/// * 충돌은 기록(여행·일정·엽서·탭 꾸미기) 한 줄 단위로 마지막에 고친 쪽이 이긴다.
/// * 사진·영상은 '{tripId}/{파일 이름}'으로 저장소에 올리고, 받는 쪽은 같은 상대 경로(media/…)에 내려받는다.
class SyncEngine {
  SyncEngine({required this.local, required this.remote, this.files, this.newId});

  final LocalSync local;
  final SyncRemote remote;
  final MediaFiles? files;

  /// 다른 계정의 여행을 떼어 낼 때 쓰는 새 id
  final String Function(String prefix)? newId;

  static const tables = ['trips', 'trip_items', 'postcards', 'tab_themes'];

  /// 서버 시각이 조금 어긋나도 놓치지 않게, 마지막으로 받은 시각보다 조금 앞부터 다시 받는다(이미 받은 것은 그대로 지나간다)
  static const overlap = Duration(seconds: 60);

  Future<SyncReport> run() async {
    final report = SyncReport();
    var members = await remote.memberships();
    await _adoptForeign(members, report);
    await _push(members, report);
    members = await remote.memberships();
    await _pull(members, report);
    return report;
  }

  /// 기기에 남은 '다른 계정 여행'(이 계정이 들어가 있지 않은 서버 여행)은 이 기기의 새 여행으로 떼어 낸다.
  Future<void> _adoptForeign(List<Membership> members, SyncReport report) async {
    final mine = {for (final m in members) m.tripId};
    for (final t in await local.trips()) {
      final owner = t.ownerId;
      if (owner == null || mine.contains(t.id)) continue;
      if (owner == remote.userId) {
        // 내 여행인데 서버에 없다(서버가 비워졌다): 다시 올린다
        await local.db.transaction(() async {
          await local.enqueueTrip(t.id);
        });
        continue;
      }
      final nt = await local.forkTrip(t.id, newId ?? _fallbackId);
      report.changedTrips
        ..add(t.id)
        ..add(nt);
    }
  }

  static int _seq = 0;
  static String _fallbackId(String p) => '$p${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}';

  // ── 올리기 ─────────────────────────────────────────

  Future<void> _push(List<Membership> members, SyncReport report) async {
    final pending = await local.pending();
    if (pending.isEmpty) return;
    final role = {for (final m in members) m.tripId: m};
    final me = remote.userId;

    // 1) 여행
    final tripSaves = <Map<String, dynamic>>[], tripDeletes = <Map<String, dynamic>>[], sent = <OutboxRow>[];
    for (final o in pending.where((o) => o.entity == 'trip')) {
      if (o.deleted) {
        final m = role[o.key];
        if (m == null) {
          // 서버에 없던 여행
        } else if (m.isOwner) {
          tripDeletes.add({'id': o.key, 'owner_id': me, 'updated_at': LocalSync.iso(o.changedAt), 'deleted_at': LocalSync.iso(o.changedAt)});
        } else {
          await remote.leaveTrip(o.key);
        }
        sent.add(o);
        continue;
      }
      final row = await local.tripRow(o.key);
      if (row != null) {
        row['owner_id'] ??= me;
        await _uploadFiles(o.key, row);
        tripSaves.add(row);
      }
      sent.add(o);
    }
    await _send('trips', tripSaves, 'id');
    await _send('trips', tripDeletes, 'id', partial: true);
    for (final r in tripSaves) {
      await local.setOwner(r['id'] as String, r['owner_id'] as String);
    }
    await local.sent(sent);
    report.pushed += tripSaves.length + tripDeletes.length;

    // 여행을 올린 뒤에는 새 여행에도 들어가 있다
    final allowed = {...role.keys, for (final r in tripSaves) r['id'] as String};

    // 2) 일정, 엽서, 꾸미기
    for (final (entity, table, conflict) in const [('item', 'trip_items', 'id'), ('postcard', 'postcards', 'item_id'), ('theme', 'tab_themes', 'trip_id,tab')]) {
      final saves = <Map<String, dynamic>>[], deletes = <Map<String, dynamic>>[], done = <OutboxRow>[];
      for (final o in pending.where((o) => o.entity == entity)) {
        done.add(o);
        if (!allowed.contains(o.tripId)) continue; // 나간 여행, 서버에 없는 여행
        if (o.deleted) {
          final at = LocalSync.iso(o.changedAt);
          deletes.add(switch (entity) {
            'item' => {'id': o.key, 'trip_id': o.tripId, 'updated_at': at, 'deleted_at': at},
            'postcard' => {'item_id': o.key, 'trip_id': o.tripId, 'updated_at': at, 'deleted_at': at},
            _ => {'trip_id': o.tripId, 'tab': LocalSync.splitThemeKey(o.key).$2, 'data': const <String, dynamic>{}, 'updated_at': at, 'deleted_at': at},
          });
          continue;
        }
        final row = switch (entity) {
          'item' => await local.itemRow(o.key),
          'postcard' => await local.postcardRow(o.key),
          _ => await local.themeRow(o.key),
        };
        if (row == null) continue;
        await _uploadFiles(o.tripId, row);
        saves.add(row);
      }
      await _send(table, saves, conflict);
      await _send(table, deletes, conflict, partial: true);
      await local.sent(done);
      report.pushed += saves.length + deletes.length;
    }
  }

  Future<void> _send(String table, List<Map<String, dynamic>> rows, String onConflict, {bool partial = false}) async {
    for (var i = 0; i < rows.length; i += 200) {
      await remote.upsert(table, rows.sublist(i, i + 200 > rows.length ? rows.length : i + 200), onConflict: onConflict, partial: partial);
    }
  }

  // ── 받기 ───────────────────────────────────────────

  Future<void> _pull(List<Membership> members, SyncReport report) async {
    final ids = {for (final m in members) m.tripId};
    final known = await local.metaSet('known_trips');
    final fresh = ids.difference(known).toList(), old = ids.intersection(known).toList();

    // 더는 들어가 있지 않은 여행(나갔거나 내보내졌거나 다른 기기에서 나감)은 기기에서 지운다
    for (final gone in known.difference(ids)) {
      final row = await local.tripRow(gone);
      if (row != null && row['owner_id'] != null) {
        await local.deleteTrip(gone);
        report.changedTrips.add(gone);
      }
    }

    final touched = <String, List<Map<String, dynamic>>>{};
    for (final table in tables) {
      final key = 'pulled:$table';
      final last = await local.meta(key);
      final rows = <Map<String, dynamic>>[
        if (old.isNotEmpty) ...await remote.pull(table, old, since: last == null ? null : DateTime.parse(last).subtract(overlap)),
        if (fresh.isNotEmpty) ...await remote.pull(table, fresh),
      ];
      DateTime? newest = last == null ? null : DateTime.parse(last);
      for (final r in rows) {
        final applied = switch (table) {
          'trips' => await local.applyTrip(r),
          'trip_items' => await local.applyItem(r),
          'postcards' => await local.applyPostcard(r),
          _ => await local.applyTheme(r),
        };
        if (applied) {
          report.pulled++;
          final tripId = (table == 'trips' ? r['id'] : r['trip_id']) as String;
          report.changedTrips.add(tripId);
          (touched[tripId] ??= []).add(r);
        }
        final at = r['server_at'] == null ? null : DateTime.parse(r['server_at'] as String);
        if (at != null && (newest == null || at.isAfter(newest))) newest = at;
      }
      if (newest != null) await local.setMeta(key, newest.toUtc().toIso8601String());
    }
    await local.setMetaSet('known_trips', ids);

    // 받은 기록이 가리키는 사진·영상 내려받기
    for (final e in touched.entries) {
      for (final r in e.value) {
        report.files += await _downloadFiles(e.key, r);
      }
    }
  }

  // ── 사진·영상 파일 ─────────────────────────────────────

  static final _mediaPath = RegExp(r'media/[^"\\\s]+');

  /// 행 안에서 앱이 관리하는 파일(문서 폴더의 media/…) 경로를 모두 찾는다(엽서 사진, 우표, 배경, 레이어·꾸미기 JSON 속 스티커)
  static Set<String> filesIn(Map<String, dynamic> row) {
    final out = <String>{};
    void scan(Object? v) {
      if (v is String) {
        if (v.startsWith('media/')) {
          if (isSafeMediaPath(v)) out.add(v);
        } else if (v.contains('media/')) {
          out.addAll(_mediaPath.allMatches(v).map((m) => m.group(0)!).where(isSafeMediaPath));
        }
      } else if (v is Map) {
        if (v['isAsset'] == true) return;
        v.values.forEach(scan);
      } else if (v is List) {
        v.forEach(scan);
      }
    }

    scan(row);
    return out;
  }

  /// 앱이 만든 파일 경로(media/파일이름)인지. 친구가 고친 기록에 'media/../…' 같은 경로를 넣어
  /// 내려받을 때 media 폴더 밖(앱 설정·DB 등)에 파일을 쓰게 하는 것을 막는다.
  @visibleForTesting
  static bool isSafeMediaPath(String path) => RegExp(r'^media/[A-Za-z0-9_\-][A-Za-z0-9_.\-]*$').hasMatch(path) && !path.contains('..');

  static String objectOf(String tripId, String path) => '$tripId/${path.substring(path.lastIndexOf('/') + 1)}';

  Future<void> _uploadFiles(String tripId, Map<String, dynamic> row) async {
    final f = files;
    if (f == null) return;
    for (final p in filesIn(row)) {
      final obj = objectOf(tripId, p);
      if (await local.isUploaded(obj)) continue;
      final file = File(f.resolve(p));
      if (!await file.exists()) continue;
      // 사진 속 위치(GPS)·기기 정보는 지우고 올린다
      await remote.upload(obj, stripImageMetadata(await file.readAsBytes()));
      await local.markUploaded(obj);
    }
  }

  Future<int> _downloadFiles(String tripId, Map<String, dynamic> row) async {
    final f = files;
    if (f == null || row['deleted_at'] != null) return 0;
    var n = 0;
    for (final p in filesIn(row)) {
      final file = File(f.resolve(p));
      if (await file.exists()) continue;
      final obj = objectOf(tripId, p);
      final bytes = await remote.download(obj);
      if (bytes == null) continue;
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      await local.markUploaded(obj);
      n++;
    }
    return n;
  }
}
