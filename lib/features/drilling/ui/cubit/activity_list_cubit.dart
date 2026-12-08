import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_limits.dart';
import '../../../../core/resources/app_failure.dart';
import '../../../../core/resources/data_state.dart';
import '../../../../core/services/image_service.dart';
import '../../data/models/drilling_activity_model.dart';
import '../../data/repositories/drilling_repository.dart';
import 'activity_list_state.dart';

class ActivityListCubit extends Cubit<ActivityListState> {
  ActivityListCubit(this._repo, this._images, this._recordStatus)
    : super(const ActivityListState());

  final DrillingRepository _repo;
  final ImageService _images;
  final RecordStatus _recordStatus;
  StreamSubscription<List<DrillingActivityModel>>? _subscription;
  Timer? _undoTimer;

  void start() {
    unawaited(_subscription?.cancel());
    emit(
      state.copyWith(status: ActivityListStatus.loading, failure: () => null),
    );
    _subscription = _repo
        .watchByStatus(_recordStatus)
        .listen(
          (items) {
            emit(
              state.copyWith(
                status: items.isEmpty
                    ? ActivityListStatus.empty
                    : ActivityListStatus.loaded,
                items: items,
                failure: () => null,
              ),
            );
          },
          onError: (Object error, StackTrace stackTrace) {
            final failure = error is AppFailure
                ? error
                : AppFailure(FailureCode.database, error);
            addError(failure, stackTrace);
            emit(
              state.copyWith(
                status: ActivityListStatus.error,
                failure: () => failure,
              ),
            );
          },
        );
  }

  Future<void> delete(DrillingActivityModel item) async {
    _flushPendingPhotoDelete();
    final result = await _repo.deleteDraft(item.id);
    if (result case DataFailed(:final failure)) {
      addError(failure, StackTrace.current);
      emit(state.copyWith(failure: () => failure));
      return;
    }
    final remaining = state.items.where((e) => e.id != item.id).toList();
    emit(
      state.copyWith(
        status: remaining.isEmpty
            ? ActivityListStatus.empty
            : ActivityListStatus.loaded,
        items: remaining,
        lastDeleted: () => item,
        failure: () => null,
      ),
    );
    final photoPath = item.photoPath;
    if (photoPath != null) {
      _undoTimer = Timer(AppLimits.undoDuration, () {
        _undoTimer = null;
        unawaited(_images.delete(photoPath));
      });
    }
  }

  Future<void> undoDelete() async {
    _undoTimer?.cancel();
    _undoTimer = null;
    final deleted = state.lastDeleted;
    if (deleted == null) return;
    final result = await _repo.restoreDraft(deleted);
    if (result case DataFailed(:final failure)) {
      addError(failure, StackTrace.current);
      emit(state.copyWith(failure: () => failure));
      return;
    }
    emit(state.copyWith(lastDeleted: () => null));
  }

  void _flushPendingPhotoDelete() {
    if (_undoTimer?.isActive ?? false) {
      _undoTimer?.cancel();
      _undoTimer = null;
      final oldPath = state.lastDeleted?.photoPath;
      if (oldPath != null) {
        unawaited(_images.delete(oldPath));
      }
    }
  }

  @override
  Future<void> close() async {
    _undoTimer?.cancel();
    _undoTimer = null;
    await _subscription?.cancel();
    await super.close();
  }
}
