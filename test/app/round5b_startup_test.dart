import '../support/deps.dart';
import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

// Round 5b item 26: the orphan sweep must not block the first frame.

class _MockPicker extends Mock implements ImagePicker {}

class _FakeImages extends ImageService {
  _FakeImages(Directory dir)
    : super(
        picker: _MockPicker(),
        compress: (_, {required int maxSide, required int quality}) async =>
            Uint8List(1),
        permission: (
          status: () async => PermissionStatus.granted,
          request: () async => PermissionStatus.granted,
          openSettings: () async => true,
        ),
        photosDir: () async => dir,
      );

  final sweeps = <Duration>[];
  bool failSweep = false;

  @override
  Future<DataState<String?>> recoverLostPhoto() async =>
      const DataSuccess(null);

  @override
  Future<void> deleteOrphans(
    Set<String> keepPaths, {
    Duration minAge = Duration.zero,
  }) {
    sweeps.add(minAge);
    if (failSweep) throw StateError('disk gone');
    return Completer<void>().future; // never completes
  }
}

void main() {
  late AppDatabase db;
  late _FakeImages images;
  late Directory tempRoot;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = AppDatabase(NativeDatabase.memory());
    tempRoot = await Directory.systemTemp.createTemp('startup_');
    images = _FakeImages(tempRoot);
  });

  tearDown(() async {
    await db.close();
    await tempRoot.delete(recursive: true);
  });

  testWidgets('bootstrap returns without waiting for the orphan sweep, '
      'and the sweep starts after the first frame', (tester) async {
    final app = await tester.runAsync(
      () => bootstrap(
        db: db,
        settings: SettingsService(SharedPreferencesAsync()),
        sensors: SensorService(
          accelerometer: () => const Stream.empty(),
          gyroscope: () => const Stream.empty(),
        ),
        images: images,
      ),
    );
    expect(app, isNotNull);
    expect(images.sweeps, isEmpty);
    await tester.pumpWidget(app!);
    await tester.pump();
    // The sweep reads the DB (real async) in the test zone: pump until done.
    for (var i = 0; i < 20 && images.sweeps.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(images.sweeps, [const Duration(seconds: 60)]);
    await tester.pumpAndSettle();
  });

  testWidgets('a failing orphan sweep is logged and does not crash the app', (
    tester,
  ) async {
    images.failSweep = true;
    final logged = <String?>[];
    final original = debugPrint;
    debugPrint = (message, {wrapWidth}) => logged.add(message);

    final app = await tester.runAsync(
      () => bootstrap(
        db: db,
        settings: SettingsService(SharedPreferencesAsync()),
        sensors: SensorService(
          accelerometer: () => const Stream.empty(),
          gyroscope: () => const Stream.empty(),
        ),
        images: images,
      ),
    );
    await tester.pumpWidget(app!);
    await tester.pump();
    for (var i = 0; i < 20 && images.sweeps.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump();

    debugPrint = original;
    expect(logged, contains('Orphan sweep failed: StateError'));
    expect(tester.takeException(), isNull);
  });

  test(
    'deleteOrphans with minAge keeps a fresh file, removes an old orphan',
    () async {
      final dir = await Directory('${tempRoot.path}/p').create();
      final fresh = File('${dir.path}/fresh.jpg')..writeAsBytesSync([1]);
      final old = File('${dir.path}/old.jpg')..writeAsBytesSync([2]);
      final kept = File('${dir.path}/kept.jpg')..writeAsBytesSync([3]);
      old.setLastModifiedSync(
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      kept.setLastModifiedSync(
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      final service = ImageService(
        picker: _MockPicker(),
        compress: (_, {required int maxSide, required int quality}) async =>
            throw UnimplementedError(),
        permission: (
          status: () async => throw UnimplementedError(),
          request: () async => throw UnimplementedError(),
          openSettings: () async => true,
        ),
        photosDir: () async => dir,
      );

      await service.deleteOrphans({
        kept.path,
      }, minAge: const Duration(seconds: 60));

      expect(fresh.existsSync(), isTrue);
      expect(old.existsSync(), isFalse);
      expect(kept.existsSync(), isTrue);
    },
  );
}
