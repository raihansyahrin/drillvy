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
  // Shows a date as the cards do. Set by the UI, because it depends on the language.
  String Function(DateTime)? _dateText;

  void start() {
    unawaited(_subscription?.cancel());
    if (state.status.isInitial) {
      emit(
        state.copyWith(status: ActivityListStatus.loading, failure: () => null),
      );
    }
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
                visible: _applyFilter(
                  items,
                  state.filter,
                  state.query,
                  state.queryStatuses,
                ),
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

  /// Filters in memory. Filter state lives in this cubit; no repo call.
  void setFilter(ActivityListFilter filter) {
    emit(
      state.copyWith(
        filter: filter,
        visible: _applyFilter(
          state.items,
          filter,
          state.query,
          state.queryStatuses,
        ),
      ),
    );
  }

  /// Searches in memory. A record matches when [query] is part of its hole ID,
  /// its date (as [dateText] shows it, or as `yyyy-MM-dd`), or an
  /// accelerometer or gyroscope value (3 decimals, comma or dot), or when its
  /// work status is in [statuses]. A blank [query] shows everything. The tab
  /// count does not change.
  void setQuery(
    String query, {
    Set<WorkStatus> statuses = const {},
    String Function(DateTime)? dateText,
  }) {
    _dateText = dateText;
    emit(
      state.copyWith(
        query: query,
        queryStatuses: statuses,
        visible: _applyFilter(state.items, state.filter, query, statuses),
      ),
    );
  }

  bool _matches(
    DrillingActivityModel item,
    String needle,
    Set<WorkStatus> statuses,
  ) {
    if (item.holeId.toLowerCase().contains(needle)) return true;
    if (statuses.contains(item.workStatus)) return true;
    final date = item.activityDate;
    if (date != null) {
      final iso =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      if (iso.contains(needle)) return true;
      if (_dateText?.call(date).toLowerCase().contains(needle) ?? false) {
        return true;
      }
    }
    final number = needle.replaceAll(',', '.');
    for (final reading in [item.accelerometer, item.gyroscope]) {
      if (reading == null) continue;
      for (final v in [reading.x, reading.y, reading.z]) {
        if (v.toStringAsFixed(3).contains(number)) return true;
      }
    }
    return false;
  }

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  List<DrillingActivityModel> _applyFilter(
    List<DrillingActivityModel> items,
    ActivityListFilter filter,
    String query,
    Set<WorkStatus> queryStatuses,
  ) {
    final needle = query.trim().toLowerCase();
    if (!filter.isActive && needle.isEmpty) return items;
    final today = _dayOf(DateTime.now());
    final from = switch (filter.date) {
      DateFilter.today => today,
      DateFilter.last7 => today.subtract(const Duration(days: 6)),
      DateFilter.last30 => today.subtract(const Duration(days: 29)),
      _ => null,
    };
    final picked = filter.date == DateFilter.picked
        ? _dayOf(filter.pickedDate ?? today)
        : null;
    final wantStatus = switch (filter.status) {
      StatusFilter.all => null,
      StatusFilter.complete => WorkStatus.complete,
      StatusFilter.notComplete => WorkStatus.notComplete,
    };
    final result = <DrillingActivityModel>[];
    for (final item in items) {
      if (wantStatus != null && item.workStatus != wantStatus) continue;
      if (needle.isNotEmpty && !_matches(item, needle, queryStatuses)) continue;
      if (filter.date != DateFilter.all) {
        final date = item.activityDate;
        if (date == null) continue;
        final day = _dayOf(date);
        if (picked != null && day != picked) continue;
        if (from != null && (day.isBefore(from) || day.isAfter(today))) {
          continue;
        }
      }
      result.add(item);
    }
    return _sorted(result, filter.sort);
  }

  // Dart's List.sort is not stable, so ties fall back to the stored index.
  static List<DrillingActivityModel> _sorted(
    List<DrillingActivityModel> items,
    ListSort sort,
  ) {
    if (sort == ListSort.newest) return items;
    final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])];
    int byIndex(int a, int b) => a.compareTo(b);
    switch (sort) {
      case ListSort.newest:
        break;
      case ListSort.oldest:
        indexed.sort((a, b) {
          final c = a.$2.updatedAt.compareTo(b.$2.updatedAt);
          return c != 0 ? c : byIndex(a.$1, b.$1);
        });
      case ListSort.holeIdAsc:
        indexed.sort((a, b) {
          final c = _naturalCompare(
            a.$2.holeId.toLowerCase(),
            b.$2.holeId.toLowerCase(),
          );
          if (c != 0) return c;
          final u = b.$2.updatedAt.compareTo(a.$2.updatedAt);
          return u != 0 ? u : byIndex(a.$1, b.$1);
        });
      case ListSort.completeFirst || ListSort.notCompleteFirst:
        final first = sort == ListSort.completeFirst
            ? WorkStatus.complete
            : WorkStatus.notComplete;
        int rank(DrillingActivityModel e) =>
            e.workStatus == null ? 2 : (e.workStatus == first ? 0 : 1);
        indexed.sort((a, b) {
          final c = rank(a.$2).compareTo(rank(b.$2));
          return c != 0 ? c : byIndex(a.$1, b.$1);
        });
    }
    return [for (final e in indexed) e.$2];
  }

  /// Natural order: digit runs compare as numbers (DH-2 before DH-10).
  static int _naturalCompare(String a, String b) {
    final re = RegExp(r'\d+|\D+');
    final pa = re.allMatches(a).map((m) => m[0]!).toList();
    final pb = re.allMatches(b).map((m) => m[0]!).toList();
    for (var i = 0; i < pa.length && i < pb.length; i++) {
      final x = pa[i], y = pb[i];
      final nx = int.tryParse(x), ny = int.tryParse(y);
      final c = (nx != null && ny != null) ? nx.compareTo(ny) : x.compareTo(y);
      if (c != 0) return c;
    }
    return pa.length.compareTo(pb.length);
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
        visible: _applyFilter(
          remaining,
          state.filter,
          state.query,
          state.queryStatuses,
        ),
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

class DraftListCubit extends ActivityListCubit {
  DraftListCubit(DrillingRepository repo, ImageService images)
    : super(repo, images, RecordStatus.draft);
}

class SubmittedListCubit extends ActivityListCubit {
  SubmittedListCubit(DrillingRepository repo, ImageService images)
    : super(repo, images, RecordStatus.submitted);
}
