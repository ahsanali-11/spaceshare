import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';

part 'local_database.g.dart';

// sqlite table definition for offline cached listings
class CachedSpaces extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get category => text()();
  TextColumn get city => text()();
  RealColumn get price => real()();
  IntColumn get capacity => integer()();
  TextColumn get imageUrl => text().withDefault(const Constant(''))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [CachedSpaces])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase()
      : super(driftDatabase(
          name: 'spaceshare_local',
          web: kIsWeb
              ? DriftWebOptions(
                  sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                  driftWorker: Uri.parse('drift_worker.js'),
                )
              : null,
        ));

  @override
  int get schemaVersion => 1;

  Future<List<CachedSpace>> getCachedSpaces() =>
      (select(cachedSpaces)..where((t) => t.isArchived.equals(false))).get();

  Future<void> saveSpaces(List<CachedSpacesCompanion> spaces) async {
    await batch((batch) {
      batch.insertAllOnConflictUpdate(cachedSpaces, spaces);
    });
  }

// replace the whole cache in a transaction so deleted/archived spaces are removed
  Future<void> replaceSpaces(List<CachedSpacesCompanion> spaces) async {
    await transaction(() async {
      await delete(cachedSpaces).go();
      if (spaces.isNotEmpty) {
        await batch((batch) {
          batch.insertAll(cachedSpaces, spaces);
        });
      }
    });
  }
}
