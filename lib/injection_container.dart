import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_info.dart';
import 'core/database/app_database.dart';
import 'core/services/error_log_service.dart';
import 'core/services/image_service.dart';
import 'core/services/sensor_service.dart';
import 'core/services/settings_service.dart';
import 'features/drilling/data/repositories/drilling_repository.dart';
import 'features/drilling/ui/cubit/activity_form_cubit.dart';
import 'features/drilling/ui/cubit/activity_list_cubit.dart';
import 'features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'features/settings/data/sample_assets.dart';
import 'features/settings/data/sample_data_seeder.dart';
import 'features/settings/ui/cubit/sample_data_cubit.dart';
import 'features/settings/ui/cubit/settings_cubit.dart';

/// The one service locator. Read a dependency with `sl<Type>()`.
final sl = GetIt.instance;

/// Registers every service, repository and cubit. Pass a value to replace the
/// real one; tests do this with fakes.
Future<void> initializeDependencies({
  AppDatabase? db,
  SettingsService? settings,
  SensorService? sensors,
  ImageService? images,
  ErrorLogService? errorLog,
}) async {
  sl
    ..registerSingleton<AppDatabase>(db ?? AppDatabase.open())
    ..registerSingleton<ErrorLogService>(
      errorLog ??
          ErrorLogService(
            logsDir: () async => Directory(
              path.join(
                (await getApplicationDocumentsDirectory()).path,
                'logs',
              ),
            ),
            appVersion: AppInfo.full,
          ),
    )
    ..registerSingleton<SettingsService>(
      settings ?? SettingsService(SharedPreferencesAsync()),
    )
    ..registerSingleton<SensorService>(sensors ?? _sensorService())
    ..registerSingleton<ImageService>(images ?? _imageService())
    ..registerSingleton<DrillingRepository>(DrillingRepository(sl()))
    ..registerSingleton<SampleDataSeeder>(
      SampleDataSeeder(
        sl(),
        (name) => copySampleAsset(name, sl<ImageService>().photosDir),
      ),
    )
    // The theme and language cubit lives for the whole app.
    ..registerSingleton<SettingsCubit>(SettingsCubit(sl()))
    ..registerFactory(ActivityWorkspaceCubit.new)
    ..registerFactory(() => ActivityFormCubit(sl(), sl(), sl()))
    ..registerFactory(() => DraftListCubit(sl(), sl()))
    ..registerFactory(() => SubmittedListCubit(sl(), sl()))
    ..registerFactory(() => SampleDataCubit(sl()));
}

SensorService _sensorService() => SensorService(
  accelerometer: () => accelerometerEventStream(
    samplingPeriod: SensorInterval.gameInterval,
  ).map((event) => (x: event.x, y: event.y, z: event.z)),
  gyroscope: () => gyroscopeEventStream(
    samplingPeriod: SensorInterval.gameInterval,
  ).map((event) => (x: event.x, y: event.y, z: event.z)),
);

ImageService _imageService() => ImageService(
  picker: ImagePicker(),
  compress: (sourcePath, {required maxSide, required quality}) =>
      FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: maxSide,
        minHeight: maxSide,
        quality: quality,
        format: ImageService.compressOptions.format,
        autoCorrectionAngle: ImageService.compressOptions.autoCorrectionAngle,
        keepExif: ImageService.compressOptions.keepExif,
      ),
  permission: (
    status: () => Permission.camera.status,
    request: () => Permission.camera.request(),
    openSettings: openAppSettings,
  ),
  photosDir: () async => Directory(
    path.join((await getApplicationDocumentsDirectory()).path, 'photos'),
  ),
);
