import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/resources/app_failure.dart';
import '../../data/models/drilling_activity_model.dart';

enum ActivityListStatus { initial, loading, loaded, empty, error }

extension ActivityListStatusX on ActivityListStatus {
  bool get isInitial => this == ActivityListStatus.initial;
  bool get isLoading => this == ActivityListStatus.loading;
  bool get isLoaded => this == ActivityListStatus.loaded;
  bool get isEmpty => this == ActivityListStatus.empty;
  bool get isError => this == ActivityListStatus.error;
}

/// Work status filter. `all` means no status filter.
enum StatusFilter { all, complete, notComplete }

/// Order of the list. `newest` is the stored order (updated_at DESC, L06).
enum ListSort { newest, oldest, holeIdAsc, completeFirst, notCompleteFirst }

/// Activity date filter. `picked` uses [ActivityListFilter.pickedDate].
enum DateFilter { all, today, last7, last30, picked }

class ActivityListFilter extends Equatable {
  const ActivityListFilter({
    this.status = StatusFilter.all,
    this.date = DateFilter.all,
    this.pickedDate,
    this.sort = ListSort.newest,
  });

  static const none = ActivityListFilter();

  final StatusFilter status;
  final DateFilter date;
  final DateTime? pickedDate;
  final ListSort sort;

  bool get isActive =>
      status != StatusFilter.all ||
      date != DateFilter.all ||
      sort != ListSort.newest;

  @override
  List<Object?> get props => [status, date, pickedDate, sort];
}

class ActivityListState extends Equatable {
  const ActivityListState({
    this.status = ActivityListStatus.initial,
    this.items = const [],
    this.visible = const [],
    this.filter = ActivityListFilter.none,
    this.query = '',
    this.queryStatuses = const {},
    this.failure,
    this.lastDeleted,
  });

  final ActivityListStatus status;

  /// All records of this tab (unfiltered). Tab counts use this list.
  final List<DrillingActivityModel> items;

  /// Records after [filter]. The list shows this list.
  final List<DrillingActivityModel> visible;
  final ActivityListFilter filter;

  /// Search text from the Home search field. Blank means no search.
  final String query;

  /// Work statuses whose label matches [query]. The UI fills this, because the
  /// labels depend on the language.
  final Set<WorkStatus> queryStatuses;
  final AppFailure? failure;
  final DrillingActivityModel? lastDeleted;

  ActivityListState copyWith({
    ActivityListStatus? status,
    List<DrillingActivityModel>? items,
    List<DrillingActivityModel>? visible,
    ActivityListFilter? filter,
    String? query,
    Set<WorkStatus>? queryStatuses,
    ValueGetter<AppFailure?>? failure,
    ValueGetter<DrillingActivityModel?>? lastDeleted,
  }) => ActivityListState(
    status: status ?? this.status,
    items: items ?? this.items,
    visible: visible ?? this.visible,
    filter: filter ?? this.filter,
    query: query ?? this.query,
    queryStatuses: queryStatuses ?? this.queryStatuses,
    failure: failure != null ? failure() : this.failure,
    lastDeleted: lastDeleted != null ? lastDeleted() : this.lastDeleted,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    visible,
    filter,
    query,
    queryStatuses,
    failure,
    lastDeleted,
  ];
}
