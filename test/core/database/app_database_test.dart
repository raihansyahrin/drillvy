import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<int> insertActivity({
    String uuid = 'uuid-1',
    String holeId = 'DH-001',
    String recordStatus = 'draft',
    String? workStatus,
  }) async {
    await db.customStatement(
      '''
      INSERT INTO drilling_activities (
        uuid,
        hole_id,
        work_status,
        record_status,
        created_at,
        updated_at
      ) VALUES (?, ?, ?, ?, ?, ?)
      ''',
      [uuid, holeId, workStatus, recordStatus, 1000, 1000],
    );
    final rows = await db
        .customSelect(
          'SELECT id FROM drilling_activities WHERE uuid = ?',
          variables: [Variable.withString(uuid)],
        )
        .get();
    return rows.single.read<int>('id');
  }

  test('rejects a work status outside complete and not_complete', () async {
    await expectLater(
      () => insertActivity(workStatus: 'done'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('rejects a record status outside draft and submitted', () async {
    await expectLater(
      () => insertActivity(recordStatus: 'approved'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('rejects two activities with the same uuid', () async {
    await insertActivity(uuid: 'dup-uuid', holeId: 'DH-001');

    await expectLater(
      () => insertActivity(uuid: 'dup-uuid', holeId: 'DH-002'),
      throwsA(isA<SqliteException>()),
    );
  });

  test(
    'rejects an empty or whitespace-only hole id at the database level',
    () async {
      await expectLater(
        () => insertActivity(uuid: 'uuid-empty', holeId: ''),
        throwsA(isA<SqliteException>()),
      );
      await expectLater(
        () => insertActivity(uuid: 'uuid-spaces', holeId: '   '),
        throwsA(isA<SqliteException>()),
      );
    },
  );

  test(
    'allows a hole id longer than 50 characters at the database level',
    () async {
      final longHoleId = 'A' * 60;
      final id = await insertActivity(uuid: 'uuid-long', holeId: longHoleId);

      expect(id, greaterThan(0));
    },
  );

  test('deleting an activity cascades to its sensor readings', () async {
    final activityId = await insertActivity(uuid: 'uuid-cascade');

    await db.customStatement(
      '''
      INSERT INTO sensor_readings (
        activity_id,
        sensor,
        x,
        y,
        z,
        std_dev,
        captured_at
      ) VALUES (?, 'accelerometer', 0.1, 9.8, 0.2, 0.01, 1000)
      ''',
      [activityId],
    );
    await db.customStatement(
      '''
      INSERT INTO sensor_readings (
        activity_id,
        sensor,
        x,
        y,
        z,
        std_dev,
        captured_at
      ) VALUES (?, 'gyroscope', 0.0, 0.0, 0.0, 0.01, 1000)
      ''',
      [activityId],
    );

    await db.customStatement('DELETE FROM drilling_activities WHERE id = ?', [
      activityId,
    ]);

    final remaining = await db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM sensor_readings WHERE activity_id = ?',
          variables: [Variable.withInt(activityId)],
        )
        .getSingle();
    expect(remaining.read<int>('cnt'), 0);
  });

  test('allows only one reading per sensor per activity', () async {
    final activityId = await insertActivity(uuid: 'uuid-sensor-unique');

    await db.customStatement(
      '''
      INSERT INTO sensor_readings (
        activity_id,
        sensor,
        x,
        y,
        z,
        std_dev,
        captured_at
      ) VALUES (?, 'accelerometer', 0.1, 9.8, 0.2, 0.01, 1000)
      ''',
      [activityId],
    );

    await expectLater(
      () => db.customStatement(
        '''
        INSERT INTO sensor_readings (
          activity_id,
          sensor,
          x,
          y,
          z,
          std_dev,
          captured_at
        ) VALUES (?, 'accelerometer', 0.2, 9.7, 0.3, 0.02, 2000)
        ''',
        [activityId],
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('opens with foreign keys on and synchronous FULL', () async {
    final fkRow = await db.customSelect('PRAGMA foreign_keys').getSingle();
    final syncRow = await db.customSelect('PRAGMA synchronous').getSingle();

    expect(fkRow.read<int>('foreign_keys'), 1);
    expect(syncRow.read<int>('synchronous'), 2);
  });
}
