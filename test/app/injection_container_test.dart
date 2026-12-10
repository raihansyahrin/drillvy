import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/sample_data_cubit.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/injection_container.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Picker extends Mock implements ImagePicker {}

void main() {
  // Every type that lib/ reads with sl<Type>(). The source scan below fails
  // when someone adds an sl<NewType>() and forgets to list and register it.
  final resolvers = <String, Object Function()>{
    'ActivityFormCubit': () => sl<ActivityFormCubit>(),
    'ActivityWorkspaceCubit': () => sl<ActivityWorkspaceCubit>(),
    'DraftListCubit': () => sl<DraftListCubit>(),
    'SubmittedListCubit': () => sl<SubmittedListCubit>(),
    'SampleDataCubit': () => sl<SampleDataCubit>(),
    'SettingsCubit': () => sl<SettingsCubit>(),
    'DrillingRepository': () => sl<DrillingRepository>(),
    'ErrorLogService': () => sl<ErrorLogService>(),
    'ImageService': () => sl<ImageService>(),
    'SampleDataSeeder': () => sl<SampleDataSeeder>(),
    'SensorService': () => sl<SensorService>(),
    'SettingsService': () => sl<SettingsService>(),
  };

  test('every sl<Type>() used in lib/ is in the resolver list', () {
    final used = <String>{};
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final m in RegExp(
        r'\bsl<(\w+)>',
      ).allMatches(file.readAsStringSync())) {
        used.add(m.group(1)!);
      }
    }
    used.remove('Type'); // the doc comment `sl<Type>()`
    expect(resolvers.keys.toSet().containsAll(used), isTrue, reason: '$used');
  });

  test('initializeDependencies registers everything lib/ reads', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final picker = _Picker();
    when(picker.retrieveLostData).thenAnswer((_) async => LostDataResponse());
    await sl.reset();
    await initializeDependencies(
      db: AppDatabase(NativeDatabase.memory()),
      settings: SettingsService(SharedPreferencesAsync()),
      sensors: SensorService(
        accelerometer: () => const Stream.empty(),
        gyroscope: () => const Stream.empty(),
      ),
      images: ImageService(
        picker: picker,
        compress: (_, {required int maxSide, required int quality}) async =>
            null,
        permission: (
          status: () async => throw UnimplementedError(),
          request: () async => throw UnimplementedError(),
          openSettings: () async => true,
        ),
        photosDir: () async => Directory.systemTemp,
      ),
      errorLog: ErrorLogService(
        logsDir: () async => Directory.systemTemp,
        appVersion: 'test',
      ),
    );
    for (final entry in resolvers.entries) {
      expect(entry.value, returnsNormally, reason: entry.key);
    }
  });
}
