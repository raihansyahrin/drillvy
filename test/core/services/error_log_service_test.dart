import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/app/app_bloc_observer.dart';
import 'package:drillvy/core/config/app_env.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

class _FailingCubit extends Cubit<int> {
  _FailingCubit() : super(0);

  void emitFailure(AppFailure failure) {
    addError(failure, StackTrace.current);
  }

  void emitError(Object error) {
    addError(error, StackTrace.current);
  }
}

void main() {
  late Directory tempRoot;
  late Directory logsDir;
  const devEnv = AppEnv(
    name: 'dev',
    appNameSuffix: ' DEV',
    showDebugTools: true,
  );

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('error_log_test_');
    logsDir = await Directory('${tempRoot.path}/logs').create(recursive: true);
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  ErrorLogService createService() => ErrorLogService(
    logsDir: () async => logsDir,
    env: devEnv,
    appVersion: '1.0.0+1',
    clock: () => DateTime.utc(2026, 12, 8, 12, 0, 0),
  );

  test('records one JSON line without form data', () async {
    final service = createService();

    await service.record(
      FailureCode.database.name,
      StackTrace.current,
      context: 'save',
    );

    final lines = await service.readAll();
    expect(lines, hasLength(1));

    final entry = jsonDecode(lines.single) as Map<String, dynamic>;
    expect(entry['time'], '2026-12-08T12:00:00.000Z');
    expect(entry['env'], 'dev');
    expect(entry['appVersion'], '1.0.0+1');
    expect(entry['type'], isNotEmpty);
    expect(entry['message'], 'database');
    expect(entry['stack'], isNotNull);
    expect(entry['context'], 'save');
    expect(File('${logsDir.path}/errors.log').existsSync(), isTrue);
  });

  test('rotates the log at 512 KB keeping one old file', () async {
    final service = createService();
    final logFile = File('${logsDir.path}/errors.log');
    await logFile.writeAsString('a' * (512 * 1024));

    await service.record('first-after-rotate', null);

    final rotatedFile = File('${logsDir.path}/errors.1.log');
    final secondRotatedFile = File('${logsDir.path}/errors.2.log');
    expect(rotatedFile.existsSync(), isTrue);
    expect(logFile.existsSync(), isTrue);
    expect(logFile.lengthSync(), lessThan(512 * 1024));
    expect(secondRotatedFile.existsSync(), isFalse);

    await logFile.writeAsString('b' * (512 * 1024));
    await service.record('second-after-rotate', null);

    expect(rotatedFile.existsSync(), isTrue);
    expect(secondRotatedFile.existsSync(), isFalse);
    final lines = await service.readAll();
    expect(lines.single, contains('second-after-rotate'));
  });

  test('truncates long messages to 500 characters', () async {
    final service = createService();

    await service.record('x' * 800, null);

    final lines = await service.readAll();
    expect(lines, hasLength(1));

    final entry = jsonDecode(lines.single) as Map<String, dynamic>;
    final message = entry['message'] as String;
    expect(message.length, 500);
  });

  test('truncates a long stack to keep each log entry bounded', () async {
    final service = createService();
    await service.record('failure', StackTrace.fromString('x' * 33000));

    final entry =
        jsonDecode((await service.readAll()).single) as Map<String, dynamic>;
    expect((entry['stack'] as String).length, 32000);
    expect(
      File('${logsDir.path}/errors.log').lengthSync(),
      lessThan(512 * 1024),
    );
  });

  test('a non-AppFailure is logged by type without sensitive text', () async {
    final previousObserver = Bloc.observer;
    final service = createService();
    Bloc.observer = AppBlocObserver(service);
    addTearDown(() => Bloc.observer = previousObserver);
    final cubit = _FailingCubit();
    addTearDown(cubit.close);

    cubit.emitError(StateError('DH-001 sensitive form data'));
    final lines = await service.readAll();
    expect(lines, hasLength(1));
    final entry = jsonDecode(lines.single) as Map<String, dynamic>;
    expect(entry['message'], 'StateError');
    expect(entry['type'], 'StateError');
    expect(lines.single, isNot(contains('DH-001')));
  });

  test('observer keeps working when local logging fails', () async {
    final previousObserver = Bloc.observer;
    Bloc.observer = AppBlocObserver(
      ErrorLogService(
        logsDir: () async => throw FileSystemException('logs unavailable'),
        env: devEnv,
        appVersion: '1.0.0+1',
      ),
    );
    addTearDown(() => Bloc.observer = previousObserver);
    final cubit = _FailingCubit();
    addTearDown(cubit.close);

    cubit.emitError(StateError('test'));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.isClosed, isFalse);
  });

  test('a cubit failure is written to the log through the observer', () async {
    final previousObserver = Bloc.observer;
    addTearDown(() {
      Bloc.observer = previousObserver;
    });

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final picker = _MockImagePicker();
    when(picker.retrieveLostData).thenAnswer((_) async => LostDataResponse());

    final service = createService();
    await bootstrap(
      db: db,
      settings: SettingsService(SharedPreferencesAsync()),
      sensors: SensorService(
        accelerometer: () => const Stream.empty(),
        gyroscope: () => const Stream.empty(),
      ),
      images: ImageService(
        picker: picker,
        compress: (_, {required int maxSide, required int quality}) async =>
            Uint8List(1000),
        permission: (
          status: () async => PermissionStatus.granted,
          request: () async => PermissionStatus.granted,
          openSettings: () async => true,
        ),
        photosDir: () async =>
            Directory('${tempRoot.path}/photos').create(recursive: true),
      ),
      errorLog: service,
    );

    final cubit = _FailingCubit();
    addTearDown(cubit.close);

    cubit.emitFailure(
      const AppFailure(FailureCode.database, 'DH-001 sensitive form data'),
    );
    await Future<void>.delayed(Duration.zero);

    final lines = await service.readAll();
    expect(lines, hasLength(1));

    final entry = jsonDecode(lines.single) as Map<String, dynamic>;
    expect(entry['message'], FailureCode.database.name);
    expect(lines.single, isNot(contains('DH-001')));
    expect(lines.single, isNot(contains('sensitive form data')));
  });
}
