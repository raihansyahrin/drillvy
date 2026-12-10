import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DrillingRepository repo;
  late DateTime currentTime;
  late int uuidCounter;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    currentTime = DateTime.utc(2026, 12, 8, 9);
    uuidCounter = 0;
    repo = DrillingRepository(
      db,
      clock: () => currentTime,
      newUuid: () {
        uuidCounter += 1;
        return 'uuid-$uuidCounter';
      },
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('saves a draft with only a hole id', () async {
    final result = await repo.saveDraft(
      const ActivityDraftModel(holeId: 'DH-001'),
    );

    expect(result, isA<DataSuccess<int>>());
    final id = (result as DataSuccess<int>).data;
    final loaded = await repo.getById(id);
    expect(loaded, isA<DataSuccess<DrillingActivityModel>>());
    final model = (loaded as DataSuccess<DrillingActivityModel>).data;
    expect(model.holeId, 'DH-001');
    expect(model.recordStatus, RecordStatus.draft);
    expect(model.uuid, 'uuid-1');
  });

  test('trims the hole id before saving', () async {
    final result = await repo.saveDraft(
      const ActivityDraftModel(holeId: '  DH-1  '),
    );

    final id = (result as DataSuccess<int>).data;
    final loaded = await repo.getById(id);
    final model = (loaded as DataSuccess<DrillingActivityModel>).data;
    expect(model.holeId, 'DH-1');
  });

  test('updating a draft keeps its id and uuid', () async {
    final first = await repo.saveDraft(
      const ActivityDraftModel(holeId: 'DH-001'),
    );
    final id = (first as DataSuccess<int>).data;

    currentTime = currentTime.add(const Duration(minutes: 1));
    final second = await repo.saveDraft(
      ActivityDraftModel(
        id: id,
        holeId: 'DH-002',
        workStatus: WorkStatus.notComplete,
      ),
    );

    expect((second as DataSuccess<int>).data, id);
    final loaded = await repo.getById(id);
    final model = (loaded as DataSuccess<DrillingActivityModel>).data;
    expect(model.uuid, 'uuid-1');
    expect(model.holeId, 'DH-002');
    expect(model.workStatus, WorkStatus.notComplete);
  });

  test('submitting a draft moves the same row to submitted', () async {
    final saved = await repo.saveDraft(
      ActivityDraftModel(
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
        accelerometer: SensorReadingModel(
          x: 0,
          y: 0,
          z: 9.81,
          stdDev: 0.01,
          capturedAt: currentTime,
        ),
        gyroscope: SensorReadingModel(
          x: 0.01,
          y: 0.02,
          z: 0.03,
          stdDev: 0.005,
          capturedAt: currentTime,
        ),
      ),
    );
    final id = (saved as DataSuccess<int>).data;

    currentTime = currentTime.add(const Duration(minutes: 2));
    final submitted = await repo.submit(
      ActivityDraftModel(
        id: id,
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
        accelerometer: SensorReadingModel(
          x: 0,
          y: 0,
          z: 9.81,
          stdDev: 0.01,
          capturedAt: currentTime,
        ),
        gyroscope: SensorReadingModel(
          x: 0.01,
          y: 0.02,
          z: 0.03,
          stdDev: 0.005,
          capturedAt: currentTime,
        ),
      ),
    );

    expect((submitted as DataSuccess<int>).data, id);

    final countRow = await db
        .customSelect('SELECT COUNT(*) AS cnt FROM drilling_activities')
        .getSingle();
    expect(countRow.read<int>('cnt'), 1);

    final loaded = await repo.getById(id);
    final model = (loaded as DataSuccess<DrillingActivityModel>).data;
    expect(model.recordStatus, RecordStatus.submitted);
    expect(model.uuid, 'uuid-1');
    expect(model.submittedAt, currentTime);
  });

  test('refuses to update a submitted activity', () async {
    final submitted = await repo.submit(
      ActivityDraftModel(
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
      ),
    );
    final id = (submitted as DataSuccess<int>).data;

    final result = await repo.saveDraft(
      ActivityDraftModel(id: id, holeId: 'DH-999'),
    );

    expect(result, isA<DataFailed<int>>());
    expect((result as DataFailed<int>).failure.code, FailureCode.notEditable);
  });

  test('refuses to delete a submitted activity', () async {
    final submitted = await repo.submit(
      ActivityDraftModel(
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
      ),
    );
    final id = (submitted as DataSuccess<int>).data;

    final result = await repo.deleteDraft(id);

    expect(result, isA<DataFailed<String?>>());
    expect(
      (result as DataFailed<String?>).failure.code,
      FailureCode.notEditable,
    );
  });

  test('watchByStatus emits only matching rows newest first', () async {
    await repo.saveDraft(const ActivityDraftModel(holeId: 'DH-OLD'));
    currentTime = currentTime.add(const Duration(seconds: 10));
    await repo.saveDraft(const ActivityDraftModel(holeId: 'DH-NEW'));
    currentTime = currentTime.add(const Duration(seconds: 10));
    await repo.submit(
      ActivityDraftModel(
        holeId: 'DH-SUB',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
      ),
    );

    final drafts = await repo.watchByStatus(RecordStatus.draft).first;
    expect(drafts.map((d) => d.holeId).toList(), ['DH-NEW', 'DH-OLD']);

    final submitted = await repo.watchByStatus(RecordStatus.submitted).first;
    expect(submitted.map((d) => d.holeId).toList(), ['DH-SUB']);
  });

  test('watchByStatus emits again after a save', () async {
    final stream = repo.watchByStatus(RecordStatus.draft);
    final expectation = expectLater(
      stream.map((list) => list.map((e) => e.holeId).toList()),
      emitsInOrder([
        isEmpty,
        ['DH-001'],
      ]),
    );

    await Future<void>.delayed(Duration.zero);
    await repo.saveDraft(const ActivityDraftModel(holeId: 'DH-001'));
    await expectation;
  });

  test('a second submit of the same id fails without a new row', () async {
    final first = await repo.submit(
      ActivityDraftModel(
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
      ),
    );
    final id = (first as DataSuccess<int>).data;

    final second = await repo.submit(
      ActivityDraftModel(
        id: id,
        holeId: 'DH-001',
        activityDate: DateTime(2026, 12, 8),
        workStatus: WorkStatus.complete,
        photoPath: '/tmp/photo.jpg',
      ),
    );

    expect(second, isA<DataFailed<int>>());
    expect((second as DataFailed<int>).failure.code, FailureCode.notEditable);

    final countRow = await db
        .customSelect('SELECT COUNT(*) AS cnt FROM drilling_activities')
        .getSingle();
    expect(countRow.read<int>('cnt'), 1);
  });

  test(
    'deleteDraft returns the photo path and restoreDraft brings back the same uuid',
    () async {
      final saved = await repo.saveDraft(
        const ActivityDraftModel(holeId: 'DH-001', photoPath: '/tmp/draft.jpg'),
      );
      final id = (saved as DataSuccess<int>).data;
      final original =
          ((await repo.getById(id)) as DataSuccess<DrillingActivityModel>).data;

      final deleted = await repo.deleteDraft(id);
      expect((deleted as DataSuccess<String?>).data, '/tmp/draft.jpg');

      final missing = await repo.getById(id);
      expect(missing, isA<DataFailed<DrillingActivityModel>>());
      expect(
        (missing as DataFailed<DrillingActivityModel>).failure.code,
        FailureCode.notFound,
      );

      final restored = await repo.restoreDraft(original);
      expect(restored, isA<DataSuccess<int>>());
      final restoredId = (restored as DataSuccess<int>).data;
      final loaded =
          ((await repo.getById(restoredId))
                  as DataSuccess<DrillingActivityModel>)
              .data;
      expect(loaded.uuid, original.uuid);
      expect(loaded.photoPath, '/tmp/draft.jpg');
    },
  );

  test('restoreDraft brings back both sensor readings', () async {
    final accel = SensorReadingModel(
      x: 0.1,
      y: 0.2,
      z: 9.8,
      stdDev: 0.02,
      capturedAt: currentTime,
    );
    final gyro = SensorReadingModel(
      x: 0.01,
      y: 0.02,
      z: 0.03,
      stdDev: 0.005,
      capturedAt: currentTime,
    );
    final saved = await repo.saveDraft(
      ActivityDraftModel(
        holeId: 'DH-001',
        accelerometer: accel,
        gyroscope: gyro,
      ),
    );
    final id = (saved as DataSuccess<int>).data;
    final original =
        ((await repo.getById(id)) as DataSuccess<DrillingActivityModel>).data;

    await repo.deleteDraft(id);
    final restored = await repo.restoreDraft(original);
    final restoredId = (restored as DataSuccess<int>).data;

    final loaded =
        ((await repo.getById(restoredId)) as DataSuccess<DrillingActivityModel>)
            .data;
    expect(loaded.accelerometer, accel);
    expect(loaded.gyroscope, gyro);
  });

  test(
    'findDuplicate matches hole id ignoring case and spaces on the same date',
    () async {
      await repo.saveDraft(
        ActivityDraftModel(
          holeId: 'DH-001',
          activityDate: DateTime(2026, 12, 8),
        ),
      );

      final match = await repo.findDuplicate(
        holeId: ' dh-001 ',
        activityDate: DateTime(2026, 12, 8),
      );

      expect(match, isNotNull);
      expect(match!.holeId, 'DH-001');
    },
  );

  test('findDuplicate ignores the activity being edited', () async {
    final saved = await repo.saveDraft(
      ActivityDraftModel(holeId: 'DH-001', activityDate: DateTime(2026, 12, 8)),
    );
    final id = (saved as DataSuccess<int>).data;

    final match = await repo.findDuplicate(
      holeId: 'DH-001',
      activityDate: DateTime(2026, 12, 8),
      excludeId: id,
    );

    expect(match, isNull);
  });

  test('different date is not a duplicate', () async {
    await repo.saveDraft(
      ActivityDraftModel(holeId: 'DH-001', activityDate: DateTime(2026, 12, 8)),
    );

    final match = await repo.findDuplicate(
      holeId: 'DH-001',
      activityDate: DateTime(2026, 12, 7),
    );

    expect(match, isNull);
  });

  test('stores activity date as YYYY-MM-DD text', () async {
    final saved = await repo.saveDraft(
      ActivityDraftModel(holeId: 'DH-001', activityDate: DateTime(2026, 12, 8)),
    );
    final id = (saved as DataSuccess<int>).data;

    final row = await db
        .customSelect(
          'SELECT activity_date FROM drilling_activities WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .getSingle();

    expect(row.read<String>('activity_date'), '2026-12-08');
    final loaded =
        ((await repo.getById(id)) as DataSuccess<DrillingActivityModel>).data;
    expect(loaded.activityDate, DateTime(2026, 12, 8));
  });

  test('maps database errors to FailureCode.database', () async {
    await db.close();

    final result = await repo.saveDraft(
      const ActivityDraftModel(holeId: 'DH-001'),
    );

    expect(result, isA<DataFailed<int>>());
    expect((result as DataFailed<int>).failure.code, FailureCode.database);
  });

  test(
    'removes sample rows by uuid or sample_ photo, keeps other rows',
    () async {
      await repo.insertSamples([
        ActivityDraftModel(
          uuid: 'sample-1',
          holeId: 'SEED-1',
          activityDate: DateTime(2026, 12, 1),
        ),
        ActivityDraftModel(
          uuid: 'legacy-random-uuid',
          holeId: 'LEGACY-1',
          activityDate: DateTime(2026, 12, 1),
          photoPath: '/docs/photos/sample_1700000000_a.jpg',
        ),
        ActivityDraftModel(
          uuid: 'manual-with-photo',
          holeId: 'MANUAL-PHOTO',
          activityDate: DateTime(2026, 12, 1),
          photoPath: '/docs/photos/IMG_1.jpg',
        ),
        ActivityDraftModel(
          uuid: 'manual-no-photo',
          holeId: 'MANUAL-NONE',
          activityDate: DateTime(2026, 12, 1),
        ),
      ], submitCount: 0);

      final removed = await repo.deleteSampleActivities();

      expect(removed, 2);
      final left = await repo.watchByStatus(RecordStatus.draft).first;
      expect(
        left.map((activity) => activity.holeId),
        unorderedEquals(['MANUAL-PHOTO', 'MANUAL-NONE']),
      );
    },
  );
}
