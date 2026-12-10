import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _draft({required int id, String? photoPath}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: photoPath,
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

  final first = _draft(id: 1, photoPath: '/photos/one.jpg');
  final second = _draft(id: 2, photoPath: '/photos/two.jpg');

  setUpAll(() {
    registerFallbackValue(first);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    controller = StreamController<List<DrillingActivityModel>>();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => controller.stream);
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => repo.deleteDraft(1),
    ).thenAnswer((_) async => const DataSuccess<String?>('/photos/one.jpg'));
    when(
      () => repo.restoreDraft(first),
    ).thenAnswer((_) async => const DataSuccess<int>(1));
  });

  tearDown(() async {
    if (!controller.isClosed) await controller.close();
  });

  ActivityListCubit buildCubit() =>
      ActivityListCubit(repo, images, RecordStatus.draft);

  blocTest<ActivityListCubit, ActivityListState>(
    'emits loading then loaded with the stream items',
    build: buildCubit,
    act: (cubit) {
      cubit.start();
      controller.add([first, second]);
    },
    expect: () => [
      isA<ActivityListState>().having(
        (s) => s.status,
        'status',
        ActivityListStatus.loading,
      ),
      isA<ActivityListState>()
          .having((s) => s.status, 'status', ActivityListStatus.loaded)
          .having((s) => s.items, 'items', [first, second]),
    ],
  );

  blocTest<ActivityListCubit, ActivityListState>(
    'emits empty when the stream gives no items',
    build: buildCubit,
    act: (cubit) {
      cubit.start();
      controller.add(const []);
    },
    expect: () => [
      isA<ActivityListState>().having(
        (s) => s.status,
        'status',
        ActivityListStatus.loading,
      ),
      isA<ActivityListState>()
          .having((s) => s.status, 'status', ActivityListStatus.empty)
          .having((s) => s.items, 'items', isEmpty),
    ],
  );

  blocTest<ActivityListCubit, ActivityListState>(
    'emits error when the stream errors',
    build: buildCubit,
    act: (cubit) {
      cubit.start();
      controller.addError(Exception('stream broke'));
    },
    expect: () => [
      isA<ActivityListState>().having(
        (s) => s.status,
        'status',
        ActivityListStatus.loading,
      ),
      isA<ActivityListState>()
          .having((s) => s.status, 'status', ActivityListStatus.error)
          .having((s) => s.failure, 'failure', isA<AppFailure>()),
    ],
  );

  test('delete removes the item and keeps it for undo', () async {
    final cubit = buildCubit()..start();
    controller.add([first, second]);
    await pumpEventQueue();

    await cubit.delete(first);

    verify(() => repo.deleteDraft(1)).called(1);
    expect(cubit.state.items, [second]);
    expect(cubit.state.lastDeleted, first);
    verifyNever(() => images.delete(any()));
    await cubit.close();
  });

  test(
    'undo restores the deleted draft with the same uuid and photo',
    () async {
      final cubit = buildCubit()..start();
      controller.add([first, second]);
      await pumpEventQueue();
      await cubit.delete(first);

      await cubit.undoDelete();

      final restored =
          verify(() => repo.restoreDraft(captureAny())).captured.single
              as DrillingActivityModel;
      expect(restored.uuid, first.uuid);
      expect(restored.photoPath, first.photoPath);
      await cubit.close();
    },
  );

  test('deletes the photo file only after eight seconds', () {
    fakeAsync((async) {
      final cubit = buildCubit()..start();
      controller.add([first, second]);
      async.flushMicrotasks();
      unawaited(cubit.delete(first));
      async.flushMicrotasks();

      async.elapse(AppLimits.undoDuration - const Duration(milliseconds: 1));
      verifyNever(() => images.delete(any()));

      async.elapse(const Duration(milliseconds: 1));
      async.flushMicrotasks();
      verify(() => images.delete('/photos/one.jpg')).called(1);
      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test('undo cancels the photo deletion', () {
    fakeAsync((async) {
      final cubit = buildCubit()..start();
      controller.add([first, second]);
      async.flushMicrotasks();
      unawaited(cubit.delete(first));
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 3));

      unawaited(cubit.undoDelete());
      async.flushMicrotasks();
      async.elapse(AppLimits.undoDuration * 2);
      async.flushMicrotasks();

      verify(() => repo.restoreDraft(first)).called(1);
      verifyNever(() => images.delete(any()));
      unawaited(cubit.close());
      async.flushMicrotasks();
    });
  });

  test('close cancels the subscription and the pending photo deletion', () {
    fakeAsync((async) {
      final cubit = buildCubit()..start();
      controller.add([first, second]);
      async.flushMicrotasks();
      expect(controller.hasListener, isTrue);
      unawaited(cubit.delete(first));
      async.flushMicrotasks();

      unawaited(cubit.close());
      async.flushMicrotasks();
      async.elapse(AppLimits.undoDuration * 2);
      async.flushMicrotasks();

      expect(controller.hasListener, isFalse);
      verifyNever(() => images.delete(any()));
    });
  });

  blocTest<ActivityListCubit, ActivityListState>(
    'does not emit loading when start is called again after loaded',
    build: () {
      controller = StreamController<List<DrillingActivityModel>>.broadcast();
      when(
        () => repo.watchByStatus(RecordStatus.draft),
      ).thenAnswer((_) => controller.stream);
      return buildCubit();
    },
    act: (cubit) async {
      cubit.start();
      controller.add([first]);
      await pumpEventQueue();
      cubit.start();
      controller.add([first, second]);
    },
    expect: () => [
      isA<ActivityListState>().having(
        (s) => s.status,
        'status',
        ActivityListStatus.loading,
      ),
      isA<ActivityListState>()
          .having((s) => s.status, 'status', ActivityListStatus.loaded)
          .having((s) => s.items, 'items', [first]),
      isA<ActivityListState>()
          .having((s) => s.status, 'status', ActivityListStatus.loaded)
          .having((s) => s.items, 'items', [first, second]),
    ],
  );
}
