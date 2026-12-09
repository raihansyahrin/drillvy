import 'dart:async';

import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/resources/data_state.dart';
import '../core/services/image_service.dart';
import '../core/services/settings_service.dart';
import '../core/theme/app_theme.dart';
import '../features/drilling/data/repositories/drilling_repository.dart';
import '../features/drilling/ui/cubit/activity_form_cubit.dart';
import '../features/drilling/ui/cubit/activity_list_cubit.dart';
import '../features/drilling/ui/cubit/activity_workspace_cubit.dart';
import '../features/settings/data/sample_assets.dart';
import '../injection_container.dart';
import 'app_bloc_observer.dart';
import 'router.dart';
import '../features/settings/ui/cubit/settings_cubit.dart';
import '../features/settings/ui/cubit/settings_state.dart';

class DrillingApp extends StatelessWidget {
  const DrillingApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) => MaterialApp.router(
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        locale: state.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeResolutionCallback: (locale, supportedLocales) {
          if (locale != null) {
            for (final supported in supportedLocales) {
              if (supported.languageCode == locale.languageCode) {
                return supported;
              }
            }
          }
          return const Locale('en');
        },
        routerConfig: router,
        builder: (context, child) {
          final brightness = Theme.of(context).brightness;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.overlayStyleFor(brightness),
            child: child!,
          );
        },
      ),
    );
  }
}

/// Builds the app after [initializeDependencies]: loads settings and the
/// database, reopens the form of a photo lost to an Android process kill, and
/// wraps [DrillingApp] in the cubits.
Future<Widget> buildApp() async {
  Bloc.observer = AppBlocObserver(sl());
  final settingsCubit = sl<SettingsCubit>();
  final images = sl<ImageService>();
  final repo = sl<DrillingRepository>();
  final lost = images.recoverLostPhoto();
  await Future.wait([settingsCubit.load(), lost, repo.ready]);
  final photoPath = switch (await lost) {
    DataSuccess(data: final path?) => path,
    _ => null,
  };
  var location = '/';
  if (photoPath != null) {
    final target = await sl<SettingsService>().pendingPhotoTarget();
    location = target == null ? '/activity/new' : '/activity/$target';
  }

  // Off the critical path: runs after the first frame. Files younger than
  // 60 s are kept, so a photo being added right now is never deleted.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(warmSampleAssets());
    unawaited(_sweepOrphans(repo, images, photoPath));
  });

  return MultiBlocProvider(
    providers: [
      BlocProvider.value(value: settingsCubit),
      BlocProvider(create: (_) => sl<ActivityWorkspaceCubit>()),
      BlocProvider(create: (_) => sl<ActivityFormCubit>()),
      BlocProvider(create: (_) => sl<DraftListCubit>()..start()),
      BlocProvider(create: (_) => sl<SubmittedListCubit>()..start()),
    ],
    child: DrillingApp(
      router: createAppRouter(
        initialLocation: location,
        recoveredPhotoPath: photoPath,
      ),
    ),
  );
}

Future<void> _sweepOrphans(
  DrillingRepository repo,
  ImageService images,
  String? recoveredPhotoPath,
) async {
  try {
    final keep = await repo.allPhotoPaths();
    if (recoveredPhotoPath != null) keep.add(recoveredPhotoPath);
    await images.deleteOrphans(keep, minAge: const Duration(seconds: 60));
  } catch (e) {
    debugPrint('Orphan sweep failed: ${e.runtimeType}');
  }
}
