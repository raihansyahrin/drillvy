import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show ValueGetter;

import '../../../../core/resources/app_failure.dart';
import '../../data/models/activity_draft_model.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import '../helper/activity_validator_helper.dart';

enum ActivityFormStatus { initial, loading, loaded, empty, error }

extension ActivityFormStatusX on ActivityFormStatus {
  bool get isInitial => this == ActivityFormStatus.initial;
  bool get isLoading => this == ActivityFormStatus.loading;
  bool get isLoaded => this == ActivityFormStatus.loaded;
  bool get isEmpty => this == ActivityFormStatus.empty;
  bool get isError => this == ActivityFormStatus.error;
}

enum FormOutcome { none, savedDraft, submitted }

class ActivityFormState extends Equatable {
  const ActivityFormState({
    this.status = ActivityFormStatus.initial,
    this.draft = ActivityDraftModel.empty,
    this.readOnly = false,
    this.invalid = const {},
    this.isSaving = false,
    this.capturing = const {},
    this.pickingPhoto = false,
    this.failure,
    this.lastSavedAt,
    this.duplicate,
    this.duplicateNotice,
    this.outcome = FormOutcome.none,
    this.isDirty = false,
    this.suggestedHoleId,
    this.submittedAt,
    this.loadedDraft,
  });

  final ActivityFormStatus status;
  final ActivityDraftModel draft;
  final bool readOnly;
  final Set<ActivityField> invalid;
  final bool isSaving;
  final Set<SensorType> capturing;
  final bool pickingPhoto;
  final AppFailure? failure;
  final DateTime? lastSavedAt;
  final DrillingActivityModel? duplicate;
  final DrillingActivityModel? duplicateNotice;
  final FormOutcome outcome;
  final bool isDirty;
  final String? suggestedHoleId;
  final DateTime? submittedAt;
  // The editable draft as loaded from the database; discard restores it.
  final ActivityDraftModel? loadedDraft;

  ActivityFormState copyWith({
    ActivityFormStatus? status,
    ActivityDraftModel? draft,
    bool? readOnly,
    Set<ActivityField>? invalid,
    bool? isSaving,
    Set<SensorType>? capturing,
    bool? pickingPhoto,
    ValueGetter<AppFailure?>? failure,
    ValueGetter<DateTime?>? lastSavedAt,
    ValueGetter<DrillingActivityModel?>? duplicate,
    ValueGetter<DrillingActivityModel?>? duplicateNotice,
    FormOutcome? outcome,
    bool? isDirty,
    ValueGetter<String?>? suggestedHoleId,
    ValueGetter<DateTime?>? submittedAt,
  }) => ActivityFormState(
    status: status ?? this.status,
    draft: draft ?? this.draft,
    readOnly: readOnly ?? this.readOnly,
    invalid: invalid ?? this.invalid,
    isSaving: isSaving ?? this.isSaving,
    capturing: capturing ?? this.capturing,
    pickingPhoto: pickingPhoto ?? this.pickingPhoto,
    failure: failure == null ? this.failure : failure(),
    lastSavedAt: lastSavedAt == null ? this.lastSavedAt : lastSavedAt(),
    duplicate: duplicate == null ? this.duplicate : duplicate(),
    duplicateNotice: duplicateNotice == null
        ? this.duplicateNotice
        : duplicateNotice(),
    outcome: outcome ?? this.outcome,
    isDirty: isDirty ?? this.isDirty,
    suggestedHoleId: suggestedHoleId == null
        ? this.suggestedHoleId
        : suggestedHoleId(),
    submittedAt: submittedAt == null ? this.submittedAt : submittedAt(),
    loadedDraft: loadedDraft,
  );

  // Fields still empty for a submit, in card order (the same order as the UI).
  Set<ActivityField> get missingFields =>
      ActivityValidatorHelper.forSubmit(draft);

  ActivityField? get firstMissingField =>
      ActivityField.values.where(missingFields.contains).firstOrNull;

  ActivityField? get firstInvalidField =>
      ActivityField.values.where(invalid.contains).firstOrNull;

  bool get hasHoleId => draft.holeId.trim().isNotEmpty;

  // Unsaved or autosaved edits on an open form: closing must ask first.
  bool get needsDiscardConfirm {
    if (readOnly) return false;
    if (isDirty) return true;
    final loaded = loadedDraft;
    return loaded != null ? loaded != draft : draft.id != null;
  }

  @override
  List<Object?> get props => [
    status,
    draft,
    readOnly,
    invalid,
    isSaving,
    capturing,
    pickingPhoto,
    failure,
    lastSavedAt,
    duplicate,
    duplicateNotice,
    outcome,
    isDirty,
    suggestedHoleId,
    submittedAt,
    loadedDraft,
  ];
}
