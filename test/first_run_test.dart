import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stamply/data/legacy_migration.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';
import 'package:stamply/services/media_files.dart';
import 'package:stamply/state/sample_data.dart';

import 'helpers.dart';

void main() {
  late TripRepository repo;
  late Directory docs, outside;
  late MediaFiles files;

  setUp(() async {
    repo = memoryRepo();
    docs = await Directory.systemTemp.createTemp('stamply_docs');
    outside = await Directory.systemTemp.createTemp('stamply_out');
    files = MediaFiles(docs.path);
  });
  tearDown(() async {
    await repo.db.close();
    await docs.delete(recursive: true);
    await outside.delete(recursive: true);
  });

  test('예전 데이터가 없으면 예시 여행을 넣는다', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(await FirstRun.run(prefs, repo, files), FirstRunResult.seeded);
    expect((await repo.trips()).map((t) => (t.id, t.country)), [(sampleTripId, 'JP'), (sampleJejuId, 'KR')]);
    expect((await repo.items(sampleTripId)).length, sampleTrip().length);
    expect((await repo.items(sampleJejuId)).length, sampleJeju().length);
  });

  test('한 번 하고 나면 다시 하지 않는다(사용자가 지운 예시가 되살아나지 않게)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await FirstRun.run(prefs, repo, files);
    await repo.deleteTrip(sampleTripId);
    await repo.deleteTrip(sampleJejuId);
    expect(await FirstRun.run(prefs, repo, files), FirstRunResult.alreadyDone);
    expect(await repo.trips(), isEmpty);
  });

  test('예전 JSON의 일정·엽서·꾸미기를 옮기고 파일 경로를 고친다', () async {
    // 문서 폴더 안의 배경 사진(예전 앱이 절대 경로로 저장), 문서 폴더 밖의 엽서 사진, 이미 사라진 파일
    final bg = File('${docs.path}/bg_schedule_1.jpg')..writeAsBytesSync([1, 2, 3]);
    final pic = File('${outside.path}/IMG_0001.JPG')..writeAsBytesSync([4, 5, 6]);
    final gone = '${outside.path}/gone.jpg';

    final items = [
      TripItem(id: 'x1', tripId: '', day: '2026-11-04', time: '12:30', text: '수프카레', done: true, order: 1,
          card: Postcard(memo: '맛있었다', media: [photo(pic.path), photo(gone), photo('assets/sample/curry.jpg', asset: true)])),
      TripItem(id: 'x2', tripId: '', day: '2026-11-06', time: '', text: '체크아웃', order: 2),
    ];
    SharedPreferences.setMockInitialValues({
      FirstRun.legacyItemsKey: jsonEncode(items.map((e) => e.toJson()).toList()),
      FirstRun.legacyThemeKey: jsonEncode({
        'schedule': TabTheme(accent: const Color(0xFFFF9500), mode: BgMode.image, imagePath: bg.path, imageDark: true).toJson(),
        'collage': TabTheme(mode: BgMode.color, color: const Color(0xFF24324A)).toJson(),
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    expect(await FirstRun.run(prefs, repo, files), FirstRunResult.migrated);

    final trip = (await repo.trips()).single;
    expect((trip.id, trip.title, trip.startDay, trip.endDay), (FirstRun.legacyTripId, 'Sapporo', '2026-11-04', '2026-11-06'));

    final got = await repo.items(FirstRun.legacyTripId);
    expect(got.map((e) => (e.id, e.tripId, e.text)), [('x1', FirstRun.legacyTripId, '수프카레'), ('x2', FirstRun.legacyTripId, '체크아웃')]);
    final media = got.first.card!.media;
    // 밖에 있던 사진은 media/로 복사되고, 사라진 파일과 asset은 경로 그대로
    expect(media[0].path, startsWith('media/'));
    expect(File(files.resolve(media[0].path)).readAsBytesSync(), [4, 5, 6]);
    expect(media[1].path, gone);
    expect((media[2].path, media[2].isAsset), ('assets/sample/curry.jpg', true));

    final themes = await repo.themes(FirstRun.legacyTripId);
    // 문서 폴더 안 파일은 복사 없이 상대 경로로
    expect(themes['schedule']!.imagePath, 'bg_schedule_1.jpg');
    expect((themes['schedule']!.accent, themes['schedule']!.isDark), (const Color(0xFFFF9500), true));
    expect(themes['collage']!.isDark, isTrue);
    expect(themes.containsKey('postcards'), isFalse);

    // 예전 데이터는 지우지 않는다
    expect(prefs.getString(FirstRun.legacyItemsKey), isNotNull);
  });

  test('예전 앱이 꾸미기만 저장했으면 예시 일정과 함께 옮긴다', () async {
    SharedPreferences.setMockInitialValues({FirstRun.legacyThemeKey: jsonEncode({'postcards': TabTheme(mode: BgMode.color).toJson()})});
    final prefs = await SharedPreferences.getInstance();
    expect(await FirstRun.run(prefs, repo, files), FirstRunResult.migrated);
    expect((await repo.items(FirstRun.legacyTripId)).length, sampleTrip().length);
    expect((await repo.themes(FirstRun.legacyTripId)).keys, ['postcards']);
  });

  test('예전에 넣은 예시 여행에 장소 좌표를 한 번만 채운다(바꾼 장소는 그대로)', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    // 좌표 없이 저장된 예전 예시 여행
    await repo.saveTrip(sampleTripInfo());
    final old = sampleTrip();
    for (final it in old) {
      it.placeInfo = null;
    }
    old[2].place = '내가 바꾼 곳';
    await repo.saveItems(old);

    final n = await FirstRun.backfillSamplePlaces(prefs, repo);
    final items = {for (final it in await repo.items(sampleTripId)) it.id: it};
    expect(n, sampleTrip().where((e) => e.placeInfo != null).length - 1);
    expect(items[old[0].id]!.placeInfo!.countryCode, 'JP');
    expect(items[old[2].id]!.placeInfo, isNull);
    expect(await FirstRun.backfillSamplePlaces(prefs, repo), 0);
  });
}
