import 'package:drift/drift.dart';

part 'database.g.dart';

/// Items listed on this phone that the backend has not fully confirmed yet.
class CapturedItems extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text()();

  /// Only the rider who captured an item may send it.
  TextColumn get userId => text()();
  TextColumn get itemTypeId => text()();
  TextColumn get conditions => text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();
  BoolColumn get countOnly => boolean().withDefault(const Constant(false))();

  /// Goes up with every edit. Synced when [syncedVersion] catches up.
  IntColumn get version => integer().withDefault(const Constant(1))();
  IntColumn get syncedVersion => integer().withDefault(const Constant(0))();

  /// The item was sent at least once, so the backend may know it.
  BoolColumn get tried => boolean().withDefault(const Constant(false))();
  BoolColumn get removed => boolean().withDefault(const Constant(false))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextAttemptAt => dateTime()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Photos that wait on this phone. The row and file go once registered.
class CapturedPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get itemId => text().references(CapturedItems, #id)();
  DateTimeColumn get capturedAt => dateTime()();
  BoolColumn get uploaded => boolean().withDefault(const Constant(false))();
  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [CapturedItems, CapturedPhotos])
class RiderDatabase extends _$RiderDatabase {
  RiderDatabase(super.e);
  @override
  int get schemaVersion => 1;
  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
