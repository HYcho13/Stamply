import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:stamply/data/database.dart';
import 'package:stamply/data/trip_repository.dart';
import 'package:stamply/models/models.dart';

/// 테스트마다 새 메모리 DB
TripRepository memoryRepo() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return TripRepository(AppDatabase(NativeDatabase.memory()));
}

TripItem item(String id, String day, String time, {String tripId = 't1', int order = 0, bool done = false, Postcard? card}) =>
    TripItem(id: id, tripId: tripId, day: day, time: time, text: id, order: order, done: done, card: card);

MediaItem photo(String path, {double aspect = .75, bool asset = false}) => MediaItem(path: path, kind: MediaKind.image, aspect: aspect, isAsset: asset);
