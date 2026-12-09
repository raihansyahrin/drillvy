import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/config/app_env.dart';
import '../core/config/app_info.dart';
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

/// Builds the app: services first, then settings and photo recovery, then the
/// router and the provider tree. Each step is a small helper below.
Future<Widget> bootstrap({
  AppDatabase? db,
  SettingsService? settings,
  SensorService? sensors,
  ImageService? images,
  ErrorLogService? errorLog,
  AppEnv? env,
}) async {
  final appEnv = env ?? AppEnv.fromEnvironment();
  final log = errorLog ?? _createErrorLog(appEnv);
  Bloc.observer = AppBlocObserver(log);

  final settingsService = settings ?? createSettingsService();
  final sensorService = sensors ?? createSensorService();
  final imageService = images ?? createImageService();
  final repo = DrillingRepository(db ?? openDatabase());
  final seeder = SampleDataSeeder(
    repo,
    (assetName) => copySampleAsset(assetName, imageService.photosDir),
  );

  final settingsCubit = SettingsCubit(settingsService);
  final start = await _loadAndRecover(
    settingsCubit,
    settingsService,
    imageService,
    repo,
  );

  // Off the critical path: runs after the first frame. Files younger than
  // 60 s are kept, so a photo being added right now is never deleted.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(warmSampleAssets());
    unawaited(_sweepOrphans(repo, imageService, start.photoPath));
  });

  final router = createAppRouter(
    initialLocation: start.location,
    recoveredPhotoPath: start.photoPath,
    env: appEnv,
  );

  return _withProviders(
    child: DrillingApp(router: router, env: appEnv),
    repo: repo,
    sensorService: sensorService,
    imageService: imageService,
    settingsService: settingsService,
    seeder: seeder,
    log: log,
    settingsCubit: settingsCubit,
    env: appEnv,
  );
}

ErrorLogService _createErrorLog(AppEnv env) => ErrorLogService(
  logsDir: () async =>
      Directory('${(await getApplicationDocumentsDirectory()).path}/logs'),
  env: env,
  appVersion: AppInfo.full,
);

/// Loads settings, the database and a photo lost to an Android process kill,
/// all at once. A recovered photo reopens the form it was taken for.
Future<({String location, String? photoPath})> _loadAndRecover(
  SettingsCubit settingsCubit,
  SettingsService settingsService,
  ImageService imageService,
  DrillingRepository repo,
) async {
  final lostFuture = imageService.recoverLostPhoto();
  await Future.wait([settingsCubit.load(), lostFuture, repo.ready]);
  if (await lostFuture case DataSuccess(data: final path?)) {
    final target = await settingsService.pendingPhotoTarget();
    return (
      location: target == null ? '/activity/new' : '/activity/$target',
      photoPath: path,
    );
  }
  return (location: '/', photoPath: null);
}

Widget _withProviders({
  required Widget child,
  required DrillingRepository repo,
  required SensorService sensorService,
  required ImageService imageService,
  required SettingsService settingsService,
  required SampleDataSeeder seeder,
  required ErrorLogService log,
  required SettingsCubit settingsCubit,
  required AppEnv env,
}) => MultiRepositoryProvider(
  providers: [
    RepositoryProvider<AppEnv>.value(value: env),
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
    child: child,
  ),
);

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
