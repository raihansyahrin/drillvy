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

class ActivityListState extends Equatable {
  const ActivityListState({
    this.status = ActivityListStatus.initial,
    this.items = const [],
    this.failure,
    this.lastDeleted,
  });

  final ActivityListStatus status;
  final List<DrillingActivityModel> items;
  final AppFailure? failure;
  final DrillingActivityModel? lastDeleted;

  ActivityListState copyWith({
    ActivityListStatus? status,
    List<DrillingActivityModel>? items,
    ValueGetter<AppFailure?>? failure,
    ValueGetter<DrillingActivityModel?>? lastDeleted,
  }) => ActivityListState(
    status: status ?? this.status,
    items: items ?? this.items,
    failure: failure != null ? failure() : this.failure,
    lastDeleted: lastDeleted != null ? lastDeleted() : this.lastDeleted,
  );

  @override
  List<Object?> get props => [status, items, failure, lastDeleted];
}
