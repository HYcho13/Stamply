import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../models/models.dart';

part 'database.g.dart';

// 모든 테이블에 updatedAt을 둔다. 7단계 동기화에서 "마지막 수정 시각 기준 병합"에 쓴다.

/// 여행 하나. 날짜 범위는 계획 단계에서 비어 있을 수 있다.
@DataClassName('TripRow')
class Trips extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get startDay => text().nullable()(); // yyyy-MM-dd
  TextColumn get endDay => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  // 스키마 4: 나라, 우표 사진, 콜라주 꾸미기(JSON)
  TextColumn get country => text().nullable()();
  TextColumn get stampPath => text().nullable()();
  TextColumn get deco => text().nullable()();
  // 스키마 5: 계정에 올린 여행이면 서버의 주인 계정 id. 기기에만 있는 여행은 null.
  TextColumn get ownerId => text().nullable()();
  // 스키마 6: 여행 도시(도시 목록 키, 예: 'JP-tokyo')
  TextColumn get city => text().nullable()();
  // 스키마 7: 목적지 목록 JSON([{country, city}]). country·city 칸은 첫 목적지로 계속 채운다(예전 빌드·서버 호환).
  TextColumn get destinations => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 일정. 여행이 지워지면 함께 지워진다.
@DataClassName('TripItemRow')
class TripItems extends Table {
  TextColumn get id => text()();
  TextColumn get tripId => text().references(Trips, #id, onDelete: KeyAction.cascade)();
  TextColumn get day => text()(); // yyyy-MM-dd
  TextColumn get time => text().withDefault(const Constant(''))(); // HH:mm 또는 ''
  TextColumn get body => text().named('text')();
  TextColumn get place => text().withDefault(const Constant(''))();
  // 검색해서 고른 장소(스키마 3). 직접 적은 장소면 모두 null.
  TextColumn get placeId => text().nullable()();
  RealColumn get placeLat => real().nullable()();
  RealColumn get placeLng => real().nullable()();
  TextColumn get placeCountry => text().nullable()(); // ISO 3166-1 alpha-2
  TextColumn get placeAddress => text().nullable()();
  TextColumn get memo => text().withDefault(const Constant(''))();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 일정마다 엽서는 하나(일정 id를 그대로 키로 쓴다).
@DataClassName('PostcardRow')
class Postcards extends Table {
  TextColumn get itemId => text().references(TripItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get memo => text().withDefault(const Constant(''))();
  /// 앞면 레이어 JSON(PostcardLayer 목록). null이면 편집기에서 열어 본 적 없는 엽서. (스키마 2)
  TextColumn get layers => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {itemId};
}

/// 엽서의 사진·영상. [path]는 문서 폴더 기준 상대 경로이거나 앱에 든 asset 경로.
@DataClassName('MediaRow')
class MediaItems extends Table {
  TextColumn get id => text()();
  TextColumn get itemId => text().references(Postcards, #itemId, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get path => text()();
  TextColumn get kind => textEnum<MediaKind>()();
  RealColumn get aspect => real()();
  BoolColumn get isAsset => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// 여행의 탭(schedule, collage, postcards)별 꾸미기
@DataClassName('TabThemeRow')
class TabThemes extends Table {
  TextColumn get tripId => text().references(Trips, #id, onDelete: KeyAction.cascade)();
  TextColumn get tab => text()();
  IntColumn get accent => integer().nullable()();
  TextColumn get mode => textEnum<BgMode>()();
  IntColumn get color => integer()();
  TextColumn get imagePath => text().nullable()();
  RealColumn get blur => real().withDefault(const Constant(0))();
  BoolColumn get imageDark => boolean().withDefault(const Constant(false))();
  /// 스키마 4: 그라데이션·프리셋 JSON
  TextColumn get extra => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {tripId, tab};
}

/// 스키마 5: 서버로 아직 보내지 않은 변경. 로그인하지 않아도 쌓아 두었다가 처음 연동할 때 한꺼번에 보낸다.
/// [entity]는 trip·item·postcard·theme, [key]는 그 행의 id(테마는 'tripId|tab').
@DataClassName('OutboxRow')
class SyncOutbox extends Table {
  TextColumn get entity => text()();
  TextColumn get key => text()();
  TextColumn get tripId => text()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get changedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {entity, key};
}

/// 스키마 5: 동기화 기록(마지막으로 받은 서버 시각 등)
@DataClassName('SyncMetaRow')
class SyncMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// 스키마 5: 서버 저장소에 이미 올린 사진·영상(문서 폴더 상대 경로)
@DataClassName('SyncedFileRow')
class SyncedFiles extends Table {
  TextColumn get path => text()();

  @override
  Set<Column> get primaryKey => {path};
}

@DriftDatabase(tables: [Trips, TripItems, Postcards, MediaItems, TabThemes, SyncOutbox, SyncMeta, SyncedFiles])
class AppDatabase extends _$AppDatabase {
  /// [executor]를 주지 않으면 앱 문서 폴더의 stamply.sqlite를 연다. 테스트는 메모리 DB를 넘긴다.
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'stamply'));

  @override
  int get schemaVersion => 7;

  /// [table]에 [column] 칸이 이미 있는지. 같은 칸을 두 번 더하면 SQLite가 오류를 내므로 확인한다.
  Future<bool> _hasColumn(String table, String column) async {
    final rows = await customSelect('PRAGMA table_info($table)').get();
    return rows.any((r) => r.data['name'] == column);
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          // 2: 엽서 편집기 레이어
          if (from < 2) await m.addColumn(postcards, postcards.layers);
          // 3: 장소 검색
          if (from < 3) {
            for (final c in [tripItems.placeId, tripItems.placeLat, tripItems.placeLng, tripItems.placeCountry, tripItems.placeAddress]) {
              await m.addColumn(tripItems, c);
            }
          }
          // 4: 여행 나라·우표·콜라주 꾸미기, 탭 배경 그라데이션·프리셋
          if (from < 4) {
            await m.addColumn(trips, trips.country);
            await m.addColumn(trips, trips.stampPath);
            await m.addColumn(trips, trips.deco);
            await m.addColumn(tabThemes, tabThemes.extra);
            // 예시 여행은 일본
            await customStatement("UPDATE trips SET country = 'JP' WHERE id IN ('sample-sapporo', 'legacy-trip')");
          }
          // 5: 로그인·동기화. 지금까지 만든 기록은 모두 '아직 안 보낸 변경'으로 둔다.
          if (from < 5) {
            await m.addColumn(trips, trips.ownerId);
            await m.createTable(syncOutbox);
            await m.createTable(syncMeta);
            await m.createTable(syncedFiles);
            await enqueueAllLocal();
          }
          // 6: 여행 도시
          // (예전 빌드를 덮어 설치해 버전만 되돌아간 DB에는 칸이 이미 있을 수 있다)
          if (from < 6 && !await _hasColumn('trips', 'city')) await m.addColumn(trips, trips.city);
          // 7: 목적지 여러 개. 비어 있으면 country·city 칸으로 읽는다.
          if (from < 7 && !await _hasColumn('trips', 'destinations')) await m.addColumn(trips, trips.destinations);
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// 기기의 모든 여행 기록을 '아직 안 보낸 변경'으로 넣는다(스키마 5로 올릴 때, 지금 데이터를 계정에 합칠 때)
  Future<void> enqueueAllLocal() async {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    await customStatement("INSERT OR REPLACE INTO sync_outbox (entity, key, trip_id, deleted, changed_at) SELECT 'trip', id, id, 0, $now FROM trips");
    await customStatement("INSERT OR REPLACE INTO sync_outbox (entity, key, trip_id, deleted, changed_at) SELECT 'item', id, trip_id, 0, $now FROM trip_items");
    await customStatement(
        "INSERT OR REPLACE INTO sync_outbox (entity, key, trip_id, deleted, changed_at) SELECT 'postcard', p.item_id, i.trip_id, 0, $now FROM postcards p JOIN trip_items i ON i.id = p.item_id");
    await customStatement("INSERT OR REPLACE INTO sync_outbox (entity, key, trip_id, deleted, changed_at) SELECT 'theme', trip_id || '|' || tab, trip_id, 0, $now FROM tab_themes");
  }
}
