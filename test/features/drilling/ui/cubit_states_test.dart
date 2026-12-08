import 'package:drillvy/features/drilling/ui/cubit/activity_form_state.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_state.dart';
import 'package:drillvy/features/settings/ui/cubit/sample_data_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each list status answers true for itself only', () {
    for (final status in ActivityListStatus.values) {
      expect(status.isInitial, status == ActivityListStatus.initial);
      expect(status.isLoading, status == ActivityListStatus.loading);
      expect(status.isLoaded, status == ActivityListStatus.loaded);
      expect(status.isEmpty, status == ActivityListStatus.empty);
      expect(status.isError, status == ActivityListStatus.error);
    }
  });

  test('each workspace status answers true for itself only', () {
    for (final status in ActivityWorkspaceStatus.values) {
      expect(status.isInitial, status == ActivityWorkspaceStatus.initial);
      expect(status.isLoading, status == ActivityWorkspaceStatus.loading);
      expect(status.isLoaded, status == ActivityWorkspaceStatus.loaded);
      expect(status.isEmpty, status == ActivityWorkspaceStatus.empty);
      expect(status.isError, status == ActivityWorkspaceStatus.error);
    }
  });

  test('each form status answers true for itself only', () {
    for (final status in ActivityFormStatus.values) {
      expect(status.isInitial, status == ActivityFormStatus.initial);
      expect(status.isLoading, status == ActivityFormStatus.loading);
      expect(status.isLoaded, status == ActivityFormStatus.loaded);
      expect(status.isEmpty, status == ActivityFormStatus.empty);
      expect(status.isError, status == ActivityFormStatus.error);
    }
  });

  test('each sample data status answers true for itself only', () {
    for (final status in SampleDataStatus.values) {
      expect(status.isInitial, status == SampleDataStatus.initial);
      expect(status.isLoading, status == SampleDataStatus.loading);
      expect(status.isLoaded, status == SampleDataStatus.loaded);
      expect(status.isEmpty, status == SampleDataStatus.empty);
      expect(status.isError, status == SampleDataStatus.error);
    }
  });

  test('a workspace state is equal to another with the same values', () {
    expect(
      const ActivityWorkspaceState(selectedId: 3),
      const ActivityWorkspaceState().copyWith(selectedId: () => 3),
    );
  });

  test('the workspace cubit ignores clearing when nothing is selected', () {
    final cubit = ActivityWorkspaceCubit();
    addTearDown(cubit.close);

    cubit.clearSelection();

    expect(cubit.state, const ActivityWorkspaceState());
  });

  test('the workspace cubit clears a selected activity', () {
    final cubit = ActivityWorkspaceCubit()..selectActivity(4);
    addTearDown(cubit.close);

    cubit.clearSelection();

    expect(cubit.state.selectedId, isNull);
    expect(cubit.state.creatingNew, isFalse);
    expect(cubit.state.status.isEmpty, isTrue);
  });

  test('the workspace cubit clears a new activity in progress', () {
    final cubit = ActivityWorkspaceCubit()..createNew();
    addTearDown(cubit.close);

    cubit.clearSelection();

    expect(cubit.state.creatingNew, isFalse);
  });
}
