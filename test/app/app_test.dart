import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

class _Deps {
  _Deps(this.tempRoot) {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsService(SharedPreferencesAsync());
    picker = _MockImagePicker();
    when(picker.retrieveLostData).thenAnswer((_) async => LostDataResponse());
    sensors = SensorService(
      accelerometer: () {
        accelerometerStreams += 1;
        return const Stream.empty();
      },
      gyroscope: () {
        gyroscopeStreams += 1;
        return const Stream.empty();
      },
    );
    images = ImageService(
      picker: picker,
      compress: (_, {required int maxSide, required int quality}) async =>
          Uint8List(1000),
      permission: (
        status: () async {
          cameraStatusCalls += 1;
          return PermissionStatus.granted;
        },
        request: () async {
          cameraRequestCalls += 1;
          return PermissionStatus.granted;
        },
        openSettings: () async => true,
      ),
      photosDir: () async => Directory('${tempRoot.path}/photos').create(),
    );
  }

  final Directory tempRoot;
  late final AppDatabase db;
  late final SettingsService settings;
  late final _MockImagePicker picker;
  late final SensorService sensors;
  late final ImageService images;
  int accelerometerStreams = 0;
  int gyroscopeStreams = 0;
  int cameraStatusCalls = 0;
  int cameraRequestCalls = 0;
}

void main() {
  late Directory tempRoot;
  late _Deps deps;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    tempRoot = await Directory.systemTemp.createTemp('app_test_');
    deps = _Deps(tempRoot);
  });

  tearDown(() async {
    await deps.db.close();
    if (tempRoot.existsSync()) await tempRoot.delete(recursive: true);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Widget Function(Widget app)? wrap,
  }) async {
    final app = (await tester.runAsync(
      () => bootstrap(
        db: deps.db,
        settings: deps.settings,
        sensors: deps.sensors,
        images: deps.images,
      ),
    ))!;
    await tester.pumpWidget(wrap == null ? app : wrap(app));
    await tester.pumpAndSettle();
  }

  testWidgets('app opens on the home page with Offline and Online tabs', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Offline'), findsWidgets);
    expect(find.text('Online'), findsWidgets);
  });

  testWidgets('an unsupported system language falls back to English', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    tester.platformDispatcher.localeTestValue = const Locale('fr');
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    await pumpApp(tester);

    final locale = Localizations.localeOf(
      tester.element(find.byType(HomePage)),
    );
    expect(locale.languageCode, 'en');
    expect(find.text('Offline'), findsWidgets);
  });

  testWidgets('app respects the disable animations setting', (tester) async {
    await pumpApp(
      tester,
      wrap: (app) => MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: app,
      ),
    );

    expect(
      MediaQuery.disableAnimationsOf(tester.element(find.byType(HomePage))),
      isTrue,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets(
    'no camera permission or sensor stream is used before a button is tapped',
    (tester) async {
      await pumpApp(tester);

      expect(find.byType(HomePage), findsOneWidget);
      expect(deps.cameraStatusCalls, 0);
      expect(deps.cameraRequestCalls, 0);
      expect(deps.accelerometerStreams, 0);
      expect(deps.gyroscopeStreams, 0);
    },
  );
}
