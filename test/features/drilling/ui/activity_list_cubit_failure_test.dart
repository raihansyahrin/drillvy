import 'dart:async';

import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _draft(int id, String photo) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: photo,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );
}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> controller;
  final first = _draft(1, '/photos/one.jpg');
  final second = _draft(2, '/photos/two.jpg');

  setUpAll(() => registerFallbackValue(first));

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    controller = StreamController<List<DrillingActivityModel>>();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => controller.stream);
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() => controller.close());

  Future<ActivityListCubit> loadedCubit() async {
    final cubit = ActivityListCubit(repo, images, RecordStatus.draft)..start();
    addTearDown(cubit.close);
    controller.add([first, second]);
    await pumpEventQueue();
    return cubit;
  }

  test(
    'a failed delete keeps the item in the list and shows the failure',
    () async {
      const failure = AppFailure(FailureCode.database);
      when(
        () => repo.deleteDraft(1),
      ).thenAnswer((_) async => const DataFailed<String?>(failure));
      final cubit = await loadedCubit();

      await cubit.delete(first);

      expect(cubit.state.items, [first, second]);
      expect(cubit.state.failure, failure);
      expect(cubit.state.lastDeleted, isNull);
    },
  );

  test(
    'a failed undo keeps the deleted item gone and shows the failure',
    () async {
      const failure = AppFailure(FailureCode.database);
      when(
        () => repo.deleteDraft(1),
      ).thenAnswer((_) async => const DataSuccess<String?>('/photos/one.jpg'));
      when(
        () => repo.restoreDraft(first),
      ).thenAnswer((_) async => const DataFailed<int>(failure));
      final cubit = await loadedCubit();
      await cubit.delete(first);

      await cubit.undoDelete();

      expect(cubit.state.failure, failure);
      expect(cubit.state.lastDeleted, first);
    },
  );

  test(
    'deleting a second draft removes the first draft photo for good',
    () async {
      when(
        () => repo.deleteDraft(any()),
      ).thenAnswer((_) async => const DataSuccess<String?>(null));
      final cubit = await loadedCubit();
      await cubit.delete(first);
      verifyNever(() => images.delete(any()));

      await cubit.delete(second);

      verify(() => images.delete('/photos/one.jpg')).called(1);
    },
  );
}
