import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DrillingRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DrillingRepository(db);
  });

  tearDown(() => db.close());

  Future<DrillingActivityModel> savedActivity() async {
    final saved = await repo.saveDraft(
      ActivityDraftModel(
        holeId: 'DH-9',
        activityDate: DateTime(2026, 12, 7),
        workStatus: WorkStatus.complete,
      ),
    );
    final id = (saved as DataSuccess<int>).data;
    return ((await repo.getById(id)) as DataSuccess<DrillingActivityModel>)
        .data;
  }

  test(
    'reading an activity fails with a database failure when the database is closed',
    () async {
      final activity = await savedActivity();
      await db.close();

      final result = await repo.getById(activity.id);

      expect(
        (result as DataFailed<DrillingActivityModel>).failure.code,
        FailureCode.database,
      );
    },
  );

  test(
    'deleting a draft fails with a database failure when the database is closed',
    () async {
      final activity = await savedActivity();
      await db.close();

      final result = await repo.deleteDraft(activity.id);

      expect(
        (result as DataFailed<String?>).failure.code,
        FailureCode.database,
      );
    },
  );

  test(
    'restoring a draft fails with a database failure when the database is closed',
    () async {
      final activity = await savedActivity();
      await db.close();

      final result = await repo.restoreDraft(activity);

      expect((result as DataFailed<int>).failure.code, FailureCode.database);
    },
  );

  test('a restored draft keeps its activity date and work status', () async {
    final activity = await savedActivity();
    await repo.deleteDraft(activity.id);

    final restored = await repo.restoreDraft(activity);

    final id = (restored as DataSuccess<int>).data;
    final loaded =
        ((await repo.getById(id)) as DataSuccess<DrillingActivityModel>).data;
    expect(loaded.activityDate, DateTime(2026, 12, 7));
    expect(loaded.workStatus, WorkStatus.complete);
  });

  test(
    'adding samples refuses more submitted records than drafts given',
    () async {
      expect(
        () => repo.insertSamples(const [
          ActivityDraftModel(holeId: 'DH-1'),
        ], submitCount: 2),
        throwsRangeError,
      );
      expect(
        () => repo.insertSamples(const [
          ActivityDraftModel(holeId: 'DH-1'),
        ], submitCount: -1),
        throwsRangeError,
      );
    },
  );

  test('a stored work status that the app does not know is rejected', () {
    expect(() => WorkStatus.fromDb('paused'), throwsArgumentError);
  });
}
