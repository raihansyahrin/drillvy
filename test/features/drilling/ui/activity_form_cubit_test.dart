import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final now = DateTime(2026, 12, 8, 10, 30);
  final today = DateTime(2026, 12, 8);

  final sampleReading = SensorReadingModel(
    x: 0.012,
    y: 9.807,
    z: 0.153,
    stdDev: 0.04,
    capturedAt: now,
  );

  final secondReading = SensorReadingModel(
    x: 0.100,
    y: 9.750,
    z: 0.200,
    stdDev: 0.03,
    capturedAt: now.add(const Duration(minutes: 1)),
  );

  DrillingActivityModel makeActivity({
    int id = 7,
    String uuid = 'uuid-7',
    String holeId = 'DH-001',
    RecordStatus recordStatus = RecordStatus.draft,
  }) {
    return DrillingActivityModel(
      id: id,
      uuid: uuid,
      holeId: holeId,
      activityDate: today,
      workStatus: WorkStatus.complete,
      photoPath: '/tmp/existing.jpg',
      accelerometer: sampleReading,
      gyroscope: sampleReading,
      recordStatus: recordStatus,
      createdAt: now,
      updatedAt: now,
      submittedAt: recordStatus == RecordStatus.submitted ? now : null,
    );
  }

  ActivityFormCubit createCubit() {
    return ActivityFormCubit(
      repo,
      sensors,
      images,
      clock: () => now,
    );
  }

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 8));
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();

    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  group('load and date handling', () {
    blocTest<ActivityFormCubit, ActivityFormState>(
      'a new form defaults the date to today',
      build: createCubit,
      act: (cubit) => cubit.load(null),
      expect: () => [
        isA<ActivityFormState>().having(
          (s) => s.status,
          'status',
          ActivityFormStatus.loaded,
        ),
      ],
      verify: (cubit) {
        expect(cubit.state.draft.activityDate, equals(today));
        expect(cubit.state.readOnly, isFalse);
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'setDate ignores a future date',
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        cubit.setDate(today.add(const Duration(days: 1)));
      },
      verify: (cubit) {
        expect(cubit.state.draft.activityDate, equals(today));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'loading a submitted activity makes the form read-only and ignores edits',
      setUp: () {
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(
            makeActivity(recordStatus: RecordStatus.submitted),
          ),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(7);
        cubit.setHoleId('DH-999');
        cubit.setDate(today.subtract(const Duration(days: 2)));
        cubit.setWorkStatus(WorkStatus.notComplete);
        await cubit.capture(SensorType.accelerometer);
        await cubit.pickPhoto(ImageSource.gallery);
        await cubit.saveDraft();
        await cubit.submit();
      },
      verify: (cubit) {
        expect(cubit.state.readOnly, isTrue);
        expect(cubit.state.draft.holeId, equals('DH-001'));
        expect(cubit.state.draft.activityDate, equals(today));
        expect(cubit.state.draft.workStatus, equals(WorkStatus.complete));
        verifyNever(() => sensors.capture(any()));
        verifyNever(() => images.pick(any()));
        verifyNever(() => repo.saveDraft(any()));
        verifyNever(() => repo.submit(any()));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'empty status when the id does not exist',
      setUp: () {
        when(() => repo.getById(99)).thenAnswer(
          (_) async => const DataFailed(AppFailure(FailureCode.notFound)),
        );
      },
      build: createCubit,
      act: (cubit) => cubit.load(99),
      verify: (cubit) {
        expect(cubit.state.status, equals(ActivityFormStatus.empty));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'error status when loading fails',
      setUp: () {
        when(() => repo.getById(99)).thenAnswer(
          (_) async => const DataFailed(AppFailure(FailureCode.database)),
        );
      },
      build: createCubit,
      act: (cubit) => cubit.load(99),
      verify: (cubit) {
        expect(cubit.state.status, equals(ActivityFormStatus.error));
        expect(cubit.state.failure?.code, equals(FailureCode.database));
      },
    );
  });

  group('autosave and flush', () {
    test('autosaves 800 ms after the last change once hole id exists', () {
      fakeAsync((async) {
        when(() => repo.saveDraft(any())).thenAnswer(
          (_) async => const DataSuccess(10),
        );

        final cubit = createCubit();
        unawaited(cubit.load(null));
        async.flushMicrotasks();

        cubit.setHoleId('DH-001');
        async.elapse(const Duration(milliseconds: 500));
        verifyNever(() => repo.saveDraft(any()));

        cubit.setWorkStatus(WorkStatus.complete);
        async.elapse(const Duration(milliseconds: 799));
        verifyNever(() => repo.saveDraft(any()));

        async.elapse(const Duration(milliseconds: 1));
        async.flushMicrotasks();

        verify(() => repo.saveDraft(any())).called(1);
        expect(cubit.state.draft.id, equals(10));
        expect(cubit.state.lastSavedAt, equals(now));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('autosave reuses the id from the first save', () {
      fakeAsync((async) {
        var saveCount = 0;
        when(() => repo.saveDraft(any())).thenAnswer((_) async {
          saveCount += 1;
          return DataSuccess(saveCount == 1 ? 42 : 42);
        });

        final cubit = createCubit();
        unawaited(cubit.load(null));
        async.flushMicrotasks();

        cubit.setHoleId('DH-001');
        async.elapse(AppLimits.autosaveDebounce);
        async.flushMicrotasks();

        cubit.setWorkStatus(WorkStatus.notComplete);
        async.elapse(AppLimits.autosaveDebounce);
        async.flushMicrotasks();

        final captured =
            verify(() => repo.saveDraft(captureAny())).captured;
        expect(captured, hasLength(2));
        expect((captured[0] as ActivityDraftModel).id, isNull);
        expect((captured[1] as ActivityDraftModel).id, equals(42));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('no autosave while hole id is blank', () {
      fakeAsync((async) {
        final cubit = createCubit();
        unawaited(cubit.load(null));
        async.flushMicrotasks();

        cubit.setDate(today.subtract(const Duration(days: 1)));
        cubit.setHoleId('   ');
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();

        verifyNever(() => repo.saveDraft(any()));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('flushAutosave saves immediately', () {
      fakeAsync((async) {
        when(() => repo.saveDraft(any())).thenAnswer(
          (_) async => const DataSuccess(12),
        );

        final cubit = createCubit();
        unawaited(cubit.load(null));
        async.flushMicrotasks();

        cubit.setHoleId('DH-012');
        unawaited(cubit.flushAutosave());
        async.flushMicrotasks();

        verify(() => repo.saveDraft(any())).called(1);
        expect(cubit.state.draft.id, equals(12));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });
  });

  group('sensors and photos', () {
    blocTest<ActivityFormCubit, ActivityFormState>(
      'capture keeps the previous reading when the sensor fails',
      setUp: () {
        var calls = 0;
        when(() => sensors.capture(SensorType.accelerometer)).thenAnswer(
          (_) async {
            calls += 1;
            if (calls == 1) {
              return DataSuccess(sampleReading);
            }
            return const DataFailed(
              AppFailure(FailureCode.sensorUnavailable),
            );
          },
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        await cubit.capture(SensorType.accelerometer);
        await cubit.capture(SensorType.accelerometer);
      },
      verify: (cubit) {
        expect(cubit.state.draft.accelerometer, equals(sampleReading));
        expect(
          cubit.state.failure?.code,
          equals(FailureCode.sensorUnavailable),
        );
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'capture stores the averaged reading',
      setUp: () {
        var calls = 0;
        when(() => sensors.capture(SensorType.gyroscope)).thenAnswer((_) async {
          calls += 1;
          return DataSuccess(calls == 1 ? sampleReading : secondReading);
        });
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        await cubit.capture(SensorType.gyroscope);
        await cubit.capture(SensorType.gyroscope);
      },
      verify: (cubit) {
        expect(cubit.state.draft.gyroscope, equals(secondReading));
        expect(cubit.state.failure, isNull);
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'a failed photo pick keeps the previous photo',
      setUp: () {
        var calls = 0;
        when(() => images.pick(ImageSource.camera)).thenAnswer((_) async {
          calls += 1;
          if (calls == 1) {
            return const DataSuccess('/tmp/first.jpg');
          }
          return const DataFailed(AppFailure(FailureCode.photoTooLarge));
        });
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        await cubit.pickPhoto(ImageSource.camera);
        await cubit.pickPhoto(ImageSource.camera);
      },
      verify: (cubit) {
        expect(cubit.state.draft.photoPath, equals('/tmp/first.jpg'));
        expect(cubit.state.failure?.code, equals(FailureCode.photoTooLarge));
        verify(() => images.pick(ImageSource.camera)).called(2);
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'cancel changes nothing',
      setUp: () {
        when(() => images.pick(ImageSource.gallery)).thenAnswer(
          (_) async => const DataSuccess<String?>(null),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        await cubit.pickPhoto(ImageSource.gallery);
      },
      verify: (cubit) {
        expect(cubit.state.draft.photoPath, isNull);
        expect(cubit.state.failure, isNull);
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'replacing a photo deletes the previous photo file after save',
      setUp: () {
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity()),
        );
        when(() => images.pick(ImageSource.gallery)).thenAnswer(
          (_) async => const DataSuccess('/tmp/new.jpg'),
        );
        when(() => repo.saveDraft(any())).thenAnswer(
          (_) async => const DataSuccess(7),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(7);
        await cubit.pickPhoto(ImageSource.gallery);
        await cubit.saveDraft();
      },
      verify: (cubit) {
        expect(cubit.state.draft.photoPath, equals('/tmp/new.jpg'));
        verify(() => images.delete('/tmp/existing.jpg')).called(1);
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'restoreLostPhoto attaches a recovered photo',
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        cubit.restoreLostPhoto('/tmp/recovered.jpg');
      },
      verify: (cubit) {
        expect(cubit.state.draft.photoPath, equals('/tmp/recovered.jpg'));
      },
    );
  });

  group('saveDraft, submit, and duplicate handling', () {
    blocTest<ActivityFormCubit, ActivityFormState>(
      'saveDraft saves a draft when only hole id is filled',
      setUp: () {
        when(() => repo.saveDraft(any())).thenAnswer(
          (_) async => const DataSuccess(1),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        cubit.setHoleId('DH-001');
        await cubit.saveDraft();
      },
      verify: (cubit) {
        verify(() => repo.saveDraft(any())).called(1);
        expect(cubit.state.outcome, equals(FormOutcome.savedDraft));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'submit with missing fields marks them invalid and saves nothing',
      build: createCubit,
      act: (cubit) async {
        await cubit.load(null);
        cubit.setHoleId('DH-001');
        cubit.setWorkStatus(WorkStatus.complete);
        await cubit.submit();
      },
      verify: (cubit) {
        expect(
          cubit.state.invalid,
          containsAll([
            ActivityField.accelerometer,
            ActivityField.gyroscope,
            ActivityField.photo,
          ]),
        );
        verifyNever(() => repo.submit(any()));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'submit succeeds when all fields are filled',
      setUp: () {
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity()),
        );
        when(() => repo.submit(any())).thenAnswer(
          (_) async => const DataSuccess(7),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(7);
        await cubit.submit();
      },
      verify: (cubit) {
        verify(() => repo.submit(any())).called(1);
        expect(cubit.state.outcome, equals(FormOutcome.submitted));
      },
    );

    test('two quick submits save once', () {
      fakeAsync((async) {
        final submitCompleter = Completer<DataState<int>>();
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity()),
        );
        when(() => repo.submit(any())).thenAnswer(
          (_) => submitCompleter.future,
        );

        final cubit = createCubit();
        unawaited(cubit.load(7));
        async.flushMicrotasks();

        cubit.setHoleId('DH-001-UPDATED');
        unawaited(cubit.submit());
        unawaited(cubit.submit());
        async.flushMicrotasks();

        verify(() => repo.submit(any())).called(1);

        submitCompleter.complete(const DataSuccess(7));
        async.elapse(const Duration(seconds: 2));
        async.flushMicrotasks();

        verifyNever(() => repo.saveDraft(any()));
        expect(cubit.state.outcome, equals(FormOutcome.submitted));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    blocTest<ActivityFormCubit, ActivityFormState>(
      'submit with a duplicate emits the duplicate and does not save',
      setUp: () {
        final existing = makeActivity(id: 99, uuid: 'uuid-99');
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity()),
        );
        when(
          () => repo.findDuplicate(
            holeId: any(named: 'holeId'),
            activityDate: any(named: 'activityDate'),
            excludeId: any(named: 'excludeId'),
          ),
        ).thenAnswer((_) async => existing);
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(7);
        await cubit.submit();
      },
      verify: (cubit) {
        expect(cubit.state.duplicate?.id, equals(99));
        verifyNever(() => repo.submit(any()));
      },
    );

    blocTest<ActivityFormCubit, ActivityFormState>(
      'submit with ignoreDuplicate saves',
      setUp: () {
        final existing = makeActivity(id: 99, uuid: 'uuid-99');
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity()),
        );
        when(
          () => repo.findDuplicate(
            holeId: any(named: 'holeId'),
            activityDate: any(named: 'activityDate'),
            excludeId: any(named: 'excludeId'),
          ),
        ).thenAnswer((_) async => existing);
        when(() => repo.submit(any())).thenAnswer(
          (_) async => const DataSuccess(7),
        );
      },
      build: createCubit,
      act: (cubit) async {
        await cubit.load(7);
        await cubit.submit(ignoreDuplicate: true);
      },
      verify: (cubit) {
        verify(() => repo.submit(any())).called(1);
        expect(cubit.state.outcome, equals(FormOutcome.submitted));
      },
    );

    test(
      'sets a duplicate notice after hole id and date match another activity',
      () {
        fakeAsync((async) {
          final existing = makeActivity(id: 99, uuid: 'uuid-99');
          when(
            () => repo.findDuplicate(
              holeId: ' dh-001 ',
              activityDate: today,
            ),
          ).thenAnswer((_) async => existing);
          when(() => repo.saveDraft(any())).thenAnswer(
            (_) async => const DataSuccess(15),
          );

          final cubit = createCubit();
          unawaited(cubit.load(null));
          async.flushMicrotasks();

          cubit.setHoleId(' dh-001 ');
          async.elapse(AppLimits.autosaveDebounce);
          async.flushMicrotasks();

          expect(cubit.state.duplicateNotice, equals(existing));
          expect(cubit.state.duplicate, isNull);

          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      },
    );

    test('autosave still saves when a duplicate notice is shown', () {
      fakeAsync((async) {
        final existing = makeActivity(id: 99, uuid: 'uuid-99');
        when(
          () => repo.findDuplicate(
            holeId: any(named: 'holeId'),
            activityDate: any(named: 'activityDate'),
            excludeId: any(named: 'excludeId'),
          ),
        ).thenAnswer((_) async => existing);
        when(() => repo.saveDraft(any())).thenAnswer(
          (_) async => const DataSuccess(16),
        );

        final cubit = createCubit();
        unawaited(cubit.load(null));
        async.flushMicrotasks();

        cubit.setHoleId('DH-001');
        async.elapse(AppLimits.autosaveDebounce);
        async.flushMicrotasks();

        expect(cubit.state.duplicateNotice, equals(existing));
        verify(() => repo.saveDraft(any())).called(1);
        expect(cubit.state.draft.id, equals(16));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });
  });
}
