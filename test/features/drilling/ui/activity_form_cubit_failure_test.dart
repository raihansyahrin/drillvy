import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  const failure = AppFailure(FailureCode.database);

  setUpAll(() => registerFallbackValue(ActivityDraftModel.empty));

  setUp(() {
    repo = _MockDrillingRepository();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: DateTime(2026, 12, 8),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataFailed<int>(failure));
  });

  Future<ActivityFormCubit> loadedCubit() async {
    final cubit = ActivityFormCubit(
      repo,
      _MockSensorService(),
      _MockImageService(),
      clock: () => DateTime(2026, 12, 8, 10, 30),
    );
    addTearDown(cubit.close);
    await cubit.load(null);
    cubit.setHoleId('DH-001');
    return cubit;
  }

  test('a failed autosave stops saving and shows the failure', () async {
    final cubit = await loadedCubit();

    await cubit.flushAutosave();

    expect(cubit.state.isSaving, isFalse);
    expect(cubit.state.failure, failure);
    expect(cubit.state.draft.id, isNull);
  });

  test(
    'a failed explicit save keeps the form open and shows the failure',
    () async {
      final cubit = await loadedCubit();

      await cubit.saveDraft();

      expect(cubit.state.isSaving, isFalse);
      expect(cubit.state.failure, failure);
      expect(cubit.state.outcome, FormOutcome.none);
      expect(cubit.state.readOnly, isFalse);
    },
  );
}
