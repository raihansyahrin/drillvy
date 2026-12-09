import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/config/app_env.dart';
import '../core/resources/data_state.dart';
import '../core/services/error_log_service.dart';
import '../core/services/image_service.dart';
import '../core/services/sensor_service.dart';
import '../core/services/settings_service.dart';
import '../features/drilling/data/repositories/drilling_repository.dart';
import '../features/drilling/ui/cubit/activity_form_cubit.dart';
import '../features/drilling/ui/cubit/activity_list_cubit.dart';
import '../features/drilling/ui/cubit/activity_workspace_cubit.dart';
import '../features/settings/data/sample_data_seeder.dart';
import '../features/settings/ui/cubit/settings_cubit.dart';
import 'app.dart';
import 'app_bloc_observer.dart';
import 'platform_adapters.dart';
import 'router.dart';

Future<Widget> bootstrap({
  AppDatabase? db,
  SettingsService? settings,
  SensorService? sensors,
  ImageService? images,
  ErrorLogService? errorLog,
  AppEnv? env,
}) async {
  final appEnv = env ?? AppEnv.fromEnvironment();
  final log =
      errorLog ??
      ErrorLogService(
        logsDir: () async => Directory(
          '${(await getApplicationDocumentsDirectory()).path}/logs',
        ),
        env: appEnv,
        appVersion: '1.0.0+1',
      );
  Bloc.observer = AppBlocObserver(log);
  final database = db ?? openDatabase();
  final settingsService = settings ?? createSettingsService();
  final sensorService = sensors ?? createSensorService();
  final imageService = images ?? createImageService();
  final repo = DrillingRepository(database);
  final seeder = SampleDataSeeder(
    repo,
    (assetName) => copySampleAsset(assetName, imageService.photosDir),
  );

  final settingsCubit = SettingsCubit(settingsService);
  final lostFuture = imageService.recoverLostPhoto();
  await Future.wait([settingsCubit.load(), lostFuture, repo.ready]);
  final lost = await lostFuture;

  var initialLocation = '/';
  String? recoveredPhotoPath;
  if (lost case DataSuccess(data: final path?)) {
    recoveredPhotoPath = path;
    final target = await settingsService.pendingPhotoTarget();
    initialLocation = target == null ? '/activity/new' : '/activity/$target';
  }

  // Off the critical path: runs after the first frame. Files younger than
  // 60 s are kept, so a photo being added right now is never deleted.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(warmSampleAssets());
    unawaited(_sweepOrphans(repo, imageService, recoveredPhotoPath));
  });

  final router = createAppRouter(
    initialLocation: initialLocation,
    recoveredPhotoPath: recoveredPhotoPath,
    env: appEnv,
  );

  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider<DrillingRepository>.value(value: repo),
      RepositoryProvider<SensorService>.value(value: sensorService),
      RepositoryProvider<ImageService>.value(value: imageService),
      RepositoryProvider<SettingsService>.value(value: settingsService),
      RepositoryProvider<SampleDataSeeder>.value(value: seeder),
      RepositoryProvider<ErrorLogService>.value(value: log),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: settingsCubit),
        BlocProvider<ActivityWorkspaceCubit>(
          create: (_) => ActivityWorkspaceCubit(),
        ),
        BlocProvider<ActivityFormCubit>(
          create: (_) => ActivityFormCubit(repo, sensorService, imageService),
        ),
        BlocProvider<DraftListCubit>(
          create: (_) => DraftListCubit(repo, imageService)..start(),
        ),
        BlocProvider<SubmittedListCubit>(
          create: (_) => SubmittedListCubit(repo, imageService)..start(),
        ),
      ],
      child: DrillingApp(router: router, env: appEnv),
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
