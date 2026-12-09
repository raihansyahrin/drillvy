import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/layout/window_size_helper.dart';
import '../core/config/app_env.dart';
import '../features/drilling/ui/cubit/activity_workspace_cubit.dart';
import '../features/drilling/ui/pages/activity_form_page.dart';
import '../features/drilling/ui/pages/activity_workspace_page.dart';
import '../features/drilling/ui/pages/home_page.dart';
import '../features/settings/ui/pages/settings_page.dart';
import '../features/settings/ui/pages/error_log_page.dart';

GoRouter createAppRouter({
  String initialLocation = '/',
  String? recoveredPhotoPath,
  AppEnv env = const AppEnv(
    name: 'dev',
    appNameSuffix: ' DEV',
    showDebugTools: true,
  ),
}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        final isDetail = state.uri.path.startsWith('/activity/');
        if (!isDetail) {
          final workspace = _maybeReadWorkspace(context);
          if (workspace != null &&
              (workspace.state.selectedId != null ||
                  workspace.state.creatingNew)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!workspace.isClosed) {
                workspace.clearSelection();
              }
            });
          }
        }
        if (context.windowSize == WindowSize.expanded) {
          return ActivityWorkspacePage(detail: isDetail ? child : null);
        }
        return child;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) {
            final tab = state.uri.queryParameters['tab'];
            return HomePage(
              initialTab: tab == 'online' ? 1 : (tab == 'offline' ? 0 : null),
            );
          },
        ),
        GoRoute(
          path: '/activity/new',
          builder: (context, state) => ActivityFormPage(
            id: null,
            recoveredPhotoPath: state.uri.toString() == initialLocation
                ? recoveredPhotoPath
                : null,
          ),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (context, state) => ActivityFormPage(
            id: int.tryParse(state.pathParameters['id'] ?? ''),
            recoveredPhotoPath: state.uri.toString() == initialLocation
                ? recoveredPhotoPath
                : null,
          ),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) => ActivityFormPage(
                id: int.tryParse(state.pathParameters['id'] ?? ''),
              ),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => SettingsPage(env: env),
    ),
    if (env.showDebugTools)
      GoRoute(
        path: '/settings/logs',
        builder: (context, state) => const ErrorLogPage(),
      ),
  ],
  errorBuilder: (context, state) => const HomePage(),
);

ActivityWorkspaceCubit? _maybeReadWorkspace(BuildContext context) {
  try {
    return context.read<ActivityWorkspaceCubit>();
  } on ProviderNotFoundException {
    return null;
  }
}
