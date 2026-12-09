import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_limits.dart';
import '../../../../core/resources/app_failure.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/services/sensor_service.dart';
import '../../data/models/activity_draft_model.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/models/sensor_reading_model.dart';
import '../../data/repositories/drilling_repository.dart';
import '../helper/activity_validator_helper.dart';
import 'activity_form_state.dart';

class ActivityFormCubit extends Cubit<ActivityFormState> {
  ActivityFormCubit(
    this._repo,
    this._sensors,
    this._images, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const ActivityFormState());

  final DrillingRepository _repo;
  final SensorService _sensors;
  final ImageService _images;
  final DateTime Function() _clock;
  Timer? _autosaveTimer;
  Timer? _undoPhotoTimer;
  DrillingActivityModel? _lastDeleted;
  bool _autosaving = false;
  bool _checkDuplicateNoticeOnAutosave = false;
  bool _discarded = false;
  // Autosaves run one after another, so discard can wait for the last one.
  Future<void> _autosaveRun = Future.value();
  final Set<String> _pendingPhotoDeletions = {};

  static String? suggestNextHoleId(String? latest) {
    if (latest == null) return null;
    final trimmed = latest.trim();
    if (trimmed.isEmpty) return null;
    final match = RegExp(r'^(.*?)(\d+)$').firstMatch(trimmed);
    if (match == null) return null;
    final prefix = match.group(1)!;
    final digits = match.group(2)!;
    final nextValue = int.tryParse(digits);
    if (nextValue == null) return null;
    final nextText = (nextValue + 1).toString().padLeft(digits.length, '0');
    return '$prefix$nextText';
  }

  Future<void> load(int? id, {bool detail = false}) async {
    _autosaveTimer?.cancel();
    _pendingPhotoDeletions.clear();
    _discarded = false;
    _checkDuplicateNoticeOnAutosave = id == null;
    if (id == null) {
      final now = _clock();
      emit(
        ActivityFormState(
          status: ActivityFormStatus.loaded,
          draft: ActivityDraftModel(
            activityDate: DateTime(now.year, now.month, now.day),
          ),
        ),
      );
      String? latest;
      try {
        latest = await _repo.latestHoleId();
      } catch (_) {
        latest = null;
      }
      if (isClosed || state.draft.id != null) return;
      final suggestion = suggestNextHoleId(latest);
      if (suggestion != null) {
        emit(state.copyWith(suggestedHoleId: () => suggestion));
      }
      return;
    }

    emit(
      state.copyWith(status: ActivityFormStatus.loading, failure: () => null),
    );
    final result = await _repo.getById(id);
    if (isClosed) return;
    switch (result) {
      case DataSuccess(:final data):
        final readOnly = detail || data.recordStatus == RecordStatus.submitted;
        emit(
          ActivityFormState(
            status: ActivityFormStatus.loaded,
            draft: data.toDraft(),
            readOnly: readOnly,
            lastSavedAt: data.updatedAt,
            submittedAt: data.recordStatus == RecordStatus.submitted
                ? (data.submittedAt ?? data.updatedAt)
                : null,
            loadedDraft: readOnly ? null : data.toDraft(),
          ),
        );
      case DataFailed(:final failure):
        addError(failure, StackTrace.current);
        emit(
          state.copyWith(
            status: failure.code == FailureCode.notFound
                ? ActivityFormStatus.empty
                : ActivityFormStatus.error,
            failure: () => failure,
          ),
        );
    }
  }

  void setDate(DateTime date) {
    if (state.readOnly) return;
    final picked = DateTime(date.year, date.month, date.day);
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    if (picked.isAfter(today)) return;
    final dateChanged = picked != state.draft.activityDate;
    if (dateChanged) {
      _checkDuplicateNoticeOnAutosave = true;
    }

    emit(
      state.copyWith(
        draft: state.draft.copyWith(activityDate: () => picked),
        invalid: {...state.invalid}..remove(ActivityField.activityDate),
        duplicateNotice: dateChanged ? () => null : null,
        outcome: FormOutcome.none,
        failure: () => null,
        duplicate: () => null,
        isDirty: true,
      ),
    );
    _scheduleAutosave();
  }

  void setHoleId(String value) {
    if (state.readOnly) return;
    final holeIdChanged = value != state.draft.holeId;
    if (holeIdChanged) {
      _checkDuplicateNoticeOnAutosave = true;
    }
    final clearNotice = value.trim().isEmpty || holeIdChanged;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(holeId: value),
        invalid: {...state.invalid}..remove(ActivityField.holeId),
        duplicateNotice: clearNotice ? () => null : null,
        outcome: FormOutcome.none,
        failure: () => null,
        duplicate: () => null,
        isDirty: true,
      ),
    );
    _scheduleAutosave();
  }

  void setWorkStatus(WorkStatus status) {
    if (state.readOnly) return;
    emit(
      state.copyWith(
        draft: state.draft.copyWith(workStatus: () => status),
        invalid: {...state.invalid}..remove(ActivityField.workStatus),
        outcome: FormOutcome.none,
        failure: () => null,
        duplicate: () => null,
        isDirty: true,
      ),
    );
    _scheduleAutosave();
  }

  Future<void> capture(SensorType type) async {
    if (state.readOnly || state.capturing.contains(type)) return;
    emit(
      state.copyWith(
        capturing: {...state.capturing, type},
        failure: () => null,
      ),
    );

    final result = await _sensors.capture(type);
    if (isClosed) return;
    final nextCapturing = {...state.capturing}..remove(type);

    switch (result) {
      case DataSuccess(:final data):
        final nextDraft = type == SensorType.accelerometer
            ? state.draft.copyWith(accelerometer: () => data)
            : state.draft.copyWith(gyroscope: () => data);
        final field = type == SensorType.accelerometer
            ? ActivityField.accelerometer
            : ActivityField.gyroscope;
        emit(
          state.copyWith(
            capturing: nextCapturing,
            draft: nextDraft,
            invalid: {...state.invalid}..remove(field),
            outcome: FormOutcome.none,
            failure: () => null,
            isDirty: true,
          ),
        );
        _scheduleAutosave();
      case DataFailed(:final failure):
        addError(failure, StackTrace.current);
        emit(state.copyWith(capturing: nextCapturing, failure: () => failure));
    }
  }

  Future<void> pickPhoto(ImageSource source) async {
    if (state.readOnly || state.pickingPhoto) return;
    emit(state.copyWith(pickingPhoto: true, failure: () => null));

    final result = await _images.pick(source);
    if (isClosed) return;

    switch (result) {
      case DataSuccess(:final data):
        if (data == null) {
          emit(state.copyWith(pickingPhoto: false));
          return;
        }
        _attachPhoto(data);
      case DataFailed(:final failure):
        addError(failure, StackTrace.current);
        emit(state.copyWith(pickingPhoto: false, failure: () => failure));
    }
  }

  void restoreLostPhoto(String path) {
    if (state.readOnly) return;
    _attachPhoto(path);
  }

  Future<void> removePhoto() async {
    if (state.readOnly || state.pickingPhoto) return;
    final previous = state.draft.photoPath;
    if (previous == null || previous.isEmpty) return;
    _pendingPhotoDeletions.remove(previous);

    emit(
      state.copyWith(
        draft: state.draft.copyWith(photoPath: () => null),
        invalid: {...state.invalid}..remove(ActivityField.photo),
        outcome: FormOutcome.none,
        failure: () => null,
        isDirty: true,
      ),
    );
    // ponytail: the loaded photo stays on disk so discard can restore it; the orphan sweep removes it later.
    if (previous != state.loadedDraft?.photoPath) {
      await _images.delete(previous);
    }
    if (!isClosed) {
      _scheduleAutosave();
    }
  }

  void _attachPhoto(String path) {
    final previous = state.draft.photoPath;
    if (previous != null && previous != path) {
      _pendingPhotoDeletions.add(previous);
    }
    _pendingPhotoDeletions.remove(path);

    emit(
      state.copyWith(
        pickingPhoto: false,
        draft: state.draft.copyWith(photoPath: () => path),
        invalid: {...state.invalid}..remove(ActivityField.photo),
        outcome: FormOutcome.none,
        failure: () => null,
        isDirty: true,
      ),
    );
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    if (state.readOnly ||
        ActivityValidatorHelper.forDraft(state.draft).isNotEmpty) {
      return;
    }
    _autosaveTimer = Timer(AppLimits.autosaveDebounce, () {
      unawaited(_persistAutosave());
    });
  }

  Future<void> flushAutosave() async {
    _autosaveTimer?.cancel();
    await _persistAutosave();
  }

  Future<void> _persistAutosave() =>
      _autosaveRun = _autosaveRun.then((_) => _writeAutosave());

  Future<void> _writeAutosave() async {
    if (isClosed ||
        _discarded ||
        state.readOnly ||
        state.isSaving ||
        _autosaving) {
      return;
    }
    if (ActivityValidatorHelper.forDraft(state.draft).isNotEmpty) return;

    _autosaving = true;
    try {
      DrillingActivityModel? notice;
      final date = state.draft.activityDate;
      if (_checkDuplicateNoticeOnAutosave && date != null) {
        notice = await _repo.findDuplicate(
          holeId: state.draft.holeId,
          activityDate: date,
          excludeId: state.draft.id,
        );
        if (isClosed) return;
      }

      final result = await _repo.saveDraft(state.draft);
      if (isClosed) return;

      switch (result) {
        case DataSuccess(:final data):
          // Keep the loaded photo file so a discard can restore it.
          await _deleteReplacedPhotos(
            keepPath: state.draft.photoPath,
            keepLoaded: true,
          );
          if (isClosed) return;
          emit(
            state.copyWith(
              draft: state.draft.copyWith(id: () => data),
              lastSavedAt: () => _clock(),
              duplicateNotice: () => notice,
              isDirty: false,
              failure: () => null,
            ),
          );
        case DataFailed(:final failure):
          addError(failure, StackTrace.current);
          emit(
            state.copyWith(
              duplicateNotice: () => notice,
              failure: () => failure,
            ),
          );
      }
    } finally {
      _autosaving = false;
    }
  }

  Future<void> saveDraft({bool ignoreDuplicate = false}) =>
      _saveExplicit(submit: false, ignoreDuplicate: ignoreDuplicate);

  Future<void> submit({bool ignoreDuplicate = false}) =>
      _saveExplicit(submit: true, ignoreDuplicate: ignoreDuplicate);

  Future<void> _saveExplicit({
    required bool submit,
    required bool ignoreDuplicate,
  }) async {
    if (state.readOnly || state.isSaving) return;
    _autosaveTimer?.cancel();

    final missing = submit
        ? ActivityValidatorHelper.forSubmit(state.draft)
        : ActivityValidatorHelper.forDraft(state.draft);
    if (missing.isNotEmpty) {
      emit(state.copyWith(invalid: missing, failure: () => null));
      return;
    }

    emit(
      state.copyWith(
        isSaving: true,
        failure: () => null,
        duplicate: () => null,
      ),
    );

    final date = state.draft.activityDate;
    if (!ignoreDuplicate && date != null) {
      final dup = await _repo.findDuplicate(
        holeId: state.draft.holeId,
        activityDate: date,
        excludeId: state.draft.id,
      );
      if (isClosed) return;
      if (dup != null) {
        emit(state.copyWith(isSaving: false, duplicate: () => dup));
        return;
      }
    }

    final result = submit
        ? await _repo.submit(state.draft)
        : await _repo.saveDraft(state.draft);
    if (isClosed) return;

    switch (result) {
      case DataSuccess(:final data):
        await _deleteReplacedPhotos(keepPath: state.draft.photoPath);
        if (isClosed) return;
        final now = _clock();
        emit(
          state.copyWith(
            isSaving: false,
            readOnly: submit ? true : state.readOnly,
            draft: state.draft.copyWith(id: () => data),
            lastSavedAt: () => now,
            submittedAt: () => submit ? now : state.submittedAt,
            outcome: submit ? FormOutcome.submitted : FormOutcome.savedDraft,
            isDirty: false,
            failure: () => null,
          ),
        );
      case DataFailed(:final failure):
        addError(failure, StackTrace.current);
        emit(state.copyWith(isSaving: false, failure: () => failure));
    }
  }

  void dismissDuplicate() {
    emit(state.copyWith(duplicate: () => null));
  }

  Future<void> _deleteReplacedPhotos({
    String? keepPath,
    bool keepLoaded = false,
  }) async {
    final loadedPhoto = keepLoaded ? state.loadedDraft?.photoPath : null;
    final toDelete = _pendingPhotoDeletions
        .where((path) => path != keepPath && path != loadedPhoto)
        .toList();
    _pendingPhotoDeletions.clear();
    for (final path in toDelete) {
      await _images.delete(path);
    }
  }

  // Drops this session's edits: restores the loaded draft, or deletes a new row.
  Future<void> discardChanges() async {
    _discarded = true;
    _autosaveTimer?.cancel();
    await _autosaveRun;
    final loaded = state.loadedDraft;
    if (loaded != null) {
      final result = await _repo.saveDraft(loaded);
      if (result case DataFailed(:final failure)) {
        addError(failure, StackTrace.current);
      }
    } else if (state.draft.id != null) {
      await deleteDraft();
    }
  }

  // Deletes the open draft. Returns true when it was removed; undo restores it.
  Future<bool> deleteDraft() async {
    final id = state.draft.id;
    if (id == null) return false;
    final loaded = await _repo.getById(id);
    if (isClosed) return false;
    if (loaded case DataFailed(:final failure)) {
      addError(failure, StackTrace.current);
      emit(state.copyWith(failure: () => failure));
      return false;
    }
    final model = (loaded as DataSuccess<DrillingActivityModel>).data;
    final result = await _repo.deleteDraft(id);
    if (isClosed) return false;
    if (result case DataFailed(:final failure)) {
      addError(failure, StackTrace.current);
      emit(state.copyWith(failure: () => failure));
      return false;
    }
    _lastDeleted = model;
    _autosaveTimer?.cancel();
    final photoPath = (result as DataSuccess<String?>).data;
    if (photoPath != null) {
      _undoPhotoTimer?.cancel();
      _undoPhotoTimer = Timer(AppLimits.undoDuration, () {
        _undoPhotoTimer = null;
        unawaited(_images.delete(photoPath));
      });
    }
    return true;
  }

  Future<void> undoDelete() async {
    _undoPhotoTimer?.cancel();
    _undoPhotoTimer = null;
    final deleted = _lastDeleted;
    if (deleted == null) return;
    _lastDeleted = null;
    final result = await _repo.restoreDraft(deleted);
    if (result case DataFailed(:final failure)) {
      addError(failure, StackTrace.current);
      if (!isClosed) emit(state.copyWith(failure: () => failure));
    }
  }

  @override
  Future<void> close() {
    _autosaveTimer?.cancel();
    return super.close();
  }
}
