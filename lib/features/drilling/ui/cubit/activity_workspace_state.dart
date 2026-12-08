import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

enum ActivityWorkspaceStatus { initial, loading, loaded, empty, error }

extension ActivityWorkspaceStatusX on ActivityWorkspaceStatus {
  bool get isInitial => this == ActivityWorkspaceStatus.initial;
  bool get isLoading => this == ActivityWorkspaceStatus.loading;
  bool get isLoaded => this == ActivityWorkspaceStatus.loaded;
  bool get isEmpty => this == ActivityWorkspaceStatus.empty;
  bool get isError => this == ActivityWorkspaceStatus.error;
}

class ActivityWorkspaceState extends Equatable {
  const ActivityWorkspaceState({
    this.status = ActivityWorkspaceStatus.loaded,
    this.selectedId,
    this.creatingNew = false,
    this.tabIndex = 0,
  });

  final ActivityWorkspaceStatus status;
  final int? selectedId;
  final bool creatingNew;
  final int tabIndex;

  ActivityWorkspaceState copyWith({
    ActivityWorkspaceStatus? status,
    ValueGetter<int?>? selectedId,
    bool? creatingNew,
    int? tabIndex,
  }) => ActivityWorkspaceState(
    status: status ?? this.status,
    selectedId: selectedId != null ? selectedId() : this.selectedId,
    creatingNew: creatingNew ?? this.creatingNew,
    tabIndex: tabIndex ?? this.tabIndex,
  );

  @override
  List<Object?> get props => [status, selectedId, creatingNew, tabIndex];
}
