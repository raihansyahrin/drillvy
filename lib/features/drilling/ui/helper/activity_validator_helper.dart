import '../../data/models/activity_draft_model.dart';

enum ActivityField {
  activityDate,
  holeId,
  accelerometer,
  gyroscope,
  photo,
  workStatus,
}

abstract final class ActivityValidatorHelper {
  static Set<ActivityField> forDraft(ActivityDraftModel draft) {
    if (draft.holeId.trim().isEmpty) {
      return {ActivityField.holeId};
    }
    return {};
  }

  static Set<ActivityField> forSubmit(ActivityDraftModel draft) {
    final missing = <ActivityField>{};
    if (draft.activityDate == null) {
      missing.add(ActivityField.activityDate);
    }
    if (draft.holeId.trim().isEmpty) {
      missing.add(ActivityField.holeId);
    }
    if (draft.accelerometer == null) {
      missing.add(ActivityField.accelerometer);
    }
    if (draft.gyroscope == null) {
      missing.add(ActivityField.gyroscope);
    }
    if (draft.photoPath == null || draft.photoPath!.isEmpty) {
      missing.add(ActivityField.photo);
    }
    if (draft.workStatus == null) {
      missing.add(ActivityField.workStatus);
    }
    return missing;
  }
}
