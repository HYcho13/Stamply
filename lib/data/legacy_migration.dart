import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/media_files.dart';
import '../state/sample_data.dart';
import 'trip_repository.dart';

/// 처음 실행할 때 한 번만 DB를 채운다.
/// - 예전 버전이 shared_preferences에 JSON으로 저장한 여행이 있으면 그것을 옮기고,
/// - 없으면 예시 여행을 넣는다.
/// 예전 JSON은 지우지 않고 그대로 둔다(문제가 생겼을 때 되살릴 수 있게).
class FirstRun {
  static const legacyItemsKey = 'stamply.items.v1';
  static const legacyThemeKey = 'stamply.theme.v1';
  static const doneKey = 'stamply.db.ready.v1';
  static const legacyTripId = 'legacy-trip';
  static const legacyTitle = 'Sapporo';
  static const tabs = ['schedule', 'collage', 'postcards'];

  /// 무엇을 했는지 돌려준다(테스트·로그용)
  static Future<FirstRunResult> run(SharedPreferences prefs, TripRepository repo, MediaFiles files) async {
    if (prefs.getBool(doneKey) ?? false) return FirstRunResult.alreadyDone;
    final rawItems = prefs.getString(legacyItemsKey);
    final rawTheme = prefs.getString(legacyThemeKey);

    final FirstRunResult result;
    if (rawItems == null && rawTheme == null) {
      await repo.saveTrip(sampleTripInfo());
      await repo.saveItems(sampleTrip());
      await repo.saveTrip(sampleJejuInfo());
      await repo.saveItems(sampleJeju());
      result = FirstRunResult.seeded;
    } else {
      await _migrate(rawItems, rawTheme, repo, files);
      result = FirstRunResult.migrated;
    }
    await prefs.setBool(doneKey, true);
    return result;
  }

  static const samplePlacesKey = 'stamply.sample.places.v1';

  /// 예전에 설치한 예시 여행에는 장소 좌표가 없다. 여정 지도가 보이도록 한 번만 채운다.
  /// 사용자가 장소를 바꾼 일정(이름이 다르거나 이미 좌표가 있는 일정)은 건드리지 않는다.
  static Future<int> backfillSamplePlaces(SharedPreferences prefs, TripRepository repo) async {
    if (prefs.getBool(samplePlacesKey) ?? false) return 0;
    var n = 0;
    for (final (tripId, sample) in [(sampleTripId, sampleTrip()), (sampleJejuId, sampleJeju())]) {
      final byId = {for (final e in sample) e.id: e};
      final changed = <TripItem>[];
      for (final it in await repo.items(tripId)) {
        final s = byId[it.id];
        if (s == null || s.placeInfo == null || it.placeInfo != null || it.place != s.place) continue;
        it.placeInfo = s.placeInfo;
        changed.add(it);
      }
      if (changed.isNotEmpty) await repo.saveItems(changed);
      n += changed.length;
    }
    await prefs.setBool(samplePlacesKey, true);
    return n;
  }

  static Future<void> _migrate(String? rawItems, String? rawTheme, TripRepository repo, MediaFiles files) async {
    // 예전 앱은 일정을 한 번도 바꾸지 않았으면 예시 일정을 저장하지 않고 보여만 줬다
    final source = rawItems == null ? sampleTrip().map((e) => e.toJson()).toList() : jsonDecode(rawItems) as List;
    final items = [for (final e in source) TripItem.fromJson(e as Map<String, dynamic>, tripId: legacyTripId)];
    for (final it in items) {
      final media = it.card?.media;
      if (media == null) continue;
      for (var i = 0; i < media.length; i++) {
        final m = media[i];
        if (m.isAsset) continue;
        media[i] = MediaItem(path: await _keepFile(m.path, files), kind: m.kind, aspect: m.aspect);
      }
    }
    final days = items.map((e) => e.day).toList()..sort();
    await repo.saveTrip(Trip(
      id: legacyTripId,
      title: legacyTitle,
      country: 'JP',
      startDay: days.isEmpty ? null : days.first,
      endDay: days.isEmpty ? null : days.last,
    ));
    await repo.saveItems(items);

    if (rawTheme != null) {
      final m = jsonDecode(rawTheme) as Map<String, dynamic>;
      for (final tab in tabs) {
        final j = m[tab];
        if (j == null) continue;
        final t = TabTheme.fromJson(j as Map<String, dynamic>);
        if (t.imagePath != null) t.imagePath = await _keepFile(t.imagePath!, files);
        await repo.saveTheme(legacyTripId, tab, t);
      }
    }
  }

  /// 문서 폴더 안 파일은 상대 경로로 바꾸고, 밖에 있는 파일은 media/로 복사한다.
  /// 파일이 이미 없으면 경로만 그대로 둔다(화면에서는 빈 칸으로 보인다).
  static Future<String> _keepFile(String path, MediaFiles files) async {
    final rel = files.toRelative(path);
    if (rel != null) return rel;
    if (await File(path).exists()) return files.import(path);
    return path;
  }
}

enum FirstRunResult { alreadyDone, seeded, migrated }
