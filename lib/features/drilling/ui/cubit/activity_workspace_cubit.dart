import 'package:flutter_bloc/flutter_bloc.dart';

import 'activity_workspace_state.dart';

class ActivityWorkspaceCubit extends Cubit<ActivityWorkspaceState> {
  ActivityWorkspaceCubit() : super(const ActivityWorkspaceState());

  void selectActivity(int id) {
    emit(
      state.copyWith(
        status: ActivityWorkspaceStatus.loaded,
        selectedId: () => id,
        creatingNew: false,
      ),
    );
  }

  void createNew() {
    emit(
      state.copyWith(
        status: ActivityWorkspaceStatus.loaded,
        selectedId: () => null,
        creatingNew: true,
      ),
    );
  }

  void clearSelection() {
    if (state.selectedId == null && !state.creatingNew) return;
    emit(
      state.copyWith(
        status: ActivityWorkspaceStatus.empty,
        selectedId: () => null,
        creatingNew: false,
      ),
    );
  }

  void setTab(int index) {
    if (state.tabIndex == index) return;
    emit(state.copyWith(tabIndex: index));
  }
}
