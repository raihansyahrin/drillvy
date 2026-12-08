import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/helper/activity_validator_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final reading = SensorReadingModel(
    x: 0.01,
    y: 9.81,
    z: 0.02,
    stdDev: 0.05,
    capturedAt: DateTime(2026, 12, 8, 9),
  );

  final completeDraft = ActivityDraftModel(
    holeId: 'DH-001',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: '/tmp/photo.jpg',
    accelerometer: reading,
    gyroscope: reading,
  );

  group('ActivityValidatorHelper.forDraft', () {
    test('draft needs only a non-blank hole id', () {
      expect(
        ActivityValidatorHelper.forDraft(ActivityDraftModel.empty),
        equals({ActivityField.holeId}),
      );
      expect(
        ActivityValidatorHelper.forDraft(
          const ActivityDraftModel(holeId: '   '),
        ),
        equals({ActivityField.holeId}),
      );
      expect(
        ActivityValidatorHelper.forDraft(
          const ActivityDraftModel(holeId: 'DH-001'),
        ),
        isEmpty,
      );
    });
  });

  group('ActivityValidatorHelper.forSubmit', () {
    test('submit lists every missing field', () {
      expect(
        ActivityValidatorHelper.forSubmit(ActivityDraftModel.empty),
        equals(ActivityField.values.toSet()),
      );

      final missingPhoto = completeDraft.copyWith(photoPath: () => null);
      expect(
        ActivityValidatorHelper.forSubmit(missingPhoto),
        equals({ActivityField.photo}),
      );

      expect(
        ActivityValidatorHelper.forSubmit(completeDraft),
        isEmpty,
      );
    });
  });
}
