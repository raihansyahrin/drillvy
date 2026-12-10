import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

@TableIndex.sql(
  'CREATE INDEX idx_activity_status_updated '
  'ON drilling_activities (record_status, updated_at DESC)',
)
@TableIndex.sql(
  'CREATE INDEX idx_activity_hole_date '
  'ON drilling_activities (lower(hole_id), activity_date)',
)
class DrillingActivities extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().unique()();
  TextColumn get holeId => text()();
  TextColumn get activityDate => text().nullable()();
  TextColumn get workStatus => text().nullable()();
  TextColumn get recordStatus => text()();
  TextColumn get photoPath => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get submittedAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (length(trim(hole_id)) >= 1)',
    "CHECK (work_status IN ('complete', 'not_complete'))",
    "CHECK (record_status IN ('draft', 'submitted'))",
  ];
}

class SensorReadings extends Table {
  IntColumn get id => integer().autoIncrement()();
  // coverage:ignore-start
  // Drift DSL: read by the code generator only, it throws if run.
  IntColumn get activityId => integer().references(
    DrillingActivities,
    #id,
    onDelete: KeyAction.cascade,
  )();
  // coverage:ignore-end
  TextColumn get sensor => text()();
  RealColumn get x => real()();
  RealColumn get y => real()();
  RealColumn get z => real()();
  RealColumn get stdDev => real()();
  IntColumn get capturedAt => integer()();

  // coverage:ignore-start
  @override
  List<Set<Column>> get uniqueKeys => [
    {activityId, sensor},
  ];
  // coverage:ignore-end

  @override
  List<String> get customConstraints => [
    "CHECK (sensor IN ('accelerometer', 'gyroscope'))",
  ];
}

@DriftDatabase(tables: [DrillingActivities, SensorReadings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e)
    : super(DatabaseConnection(e, closeStreamsSynchronously: true));

  AppDatabase.open() : super(driftDatabase(name: 'drillvy'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA synchronous = FULL');
    },
  );
}
