import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements DrillingRepository {}

class _MockSensors extends Mock implements SensorService {}

class _MockImages extends Mock implements ImageService {}

void main() {
  const failure = AppFailure(FailureCode.database);
  final now = DateTime(2026, 12, 8, 10, 30);
  final reading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.2,
    stdDev: 0.04,
    capturedAt: now,
  );
  final activity = DrillingActivityModel(
    id: 7,
    uuid: 'uuid-7',
    holeId: 'DH-001',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: '/tmp/photo.jpg',
    accelerometer: reading,
    gyroscope: reading,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );

  late _MockRepo repo;
  late _MockImages images;

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(activity);
  });

  setUp(() {
    repo = _MockRepo();
    images = _MockImages();
    when(() => repo.getById(7)).thenAnswer((_) async => DataSuccess(activity));
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  Future<ActivityFormCubit> loaded() async {
    final cubit = ActivityFormCubit(
      repo,
      _MockSensors(),
      images,
      clock: () => now,
    );
    addTearDown(cubit.close);
    await cubit.load(7);
    return cubit;
  }

  test('discard reports a failure when restoring the draft fails', () async {
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataFailed<int>(failure));
    final cubit = await loaded();
    await cubit.discardChanges();
    verify(() => repo.saveDraft(any())).called(1);
  });

  test('delete fails when the draft cannot be read', () async {
    final cubit = await loaded();
    when(
      () => repo.getById(7),
    ).thenAnswer((_) async => const DataFailed<DrillingActivityModel>(failure));
    expect(await cubit.deleteDraft(), isFalse);
    expect(cubit.state.failure, failure);
  });

  test('delete fails when the repository cannot remove the draft', () async {
    final cubit = await loaded();
    when(
      () => repo.deleteDraft(7),
    ).thenAnswer((_) async => const DataFailed<String?>(failure));
    expect(await cubit.deleteDraft(), isFalse);
    expect(cubit.state.failure, failure);
  });

  test('the photo is deleted once the undo time passes', () {
    fakeAsync((async) {
      when(
        () => repo.deleteDraft(7),
      ).thenAnswer((_) async => const DataSuccess<String?>('/tmp/photo.jpg'));
      late ActivityFormCubit cubit;
      loaded().then((c) => cubit = c);
      async.flushMicrotasks();
      var deleted = false;
      cubit.deleteDraft().then((v) => deleted = v);
      async.flushMicrotasks();
      expect(deleted, isTrue);
      verifyNever(() => images.delete('/tmp/photo.jpg'));
      async.elapse(const Duration(seconds: 5));
      verify(() => images.delete('/tmp/photo.jpg')).called(1);
    });
  });

  test('undo shows a failure when the restore fails', () async {
    when(
      () => repo.deleteDraft(7),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => repo.restoreDraft(any()),
    ).thenAnswer((_) async => const DataFailed<int>(failure));
    final cubit = await loaded();
    expect(await cubit.deleteDraft(), isTrue);
    await cubit.undoDelete();
    expect(cubit.state.failure, failure);
  });
}
