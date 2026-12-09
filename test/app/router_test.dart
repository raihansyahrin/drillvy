import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/core/config/app_env.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/widgets/app_skeleton.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/settings/ui/pages/error_log_page.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

class _StubLogService extends ErrorLogService {
  _StubLogService(AppEnv env, Directory directory, this._onReadAll)
    : super(logsDir: () async => directory, env: env, appVersion: '1.0.0+1');

  final Future<List<String>> Function() _onReadAll;
  int readAllCalls = 0;

  @override
  Future<List<String>> readAll() {
    readAllCalls += 1;
    return _onReadAll();
  }
}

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
    AppEnv? env,
    ErrorLogService? errorLog,
  }) async {
    final app = (await tester.runAsync(
      () => bootstrap(
        db: deps.db,
        settings: deps.settings,
        sensors: deps.sensors,
        images: deps.images,
        env: env,
        errorLog: errorLog,
      ),
    ))!;
    await tester.pumpWidget(wrap == null ? app : wrap(app));
    await tester.pumpAndSettle();
  }

  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  Future<void> goTo(WidgetTester tester, String location) async {
    routerOf(tester).go(location);
    await tester.pumpAndSettle();
  }

  int homeTabIndex(WidgetTester tester) {
    final bar = tester.widget<TabBar>(find.byType(TabBar));
    final controller =
        bar.controller ??
        DefaultTabController.of(tester.element(find.byType(TabBar)));
    return controller.index;
  }

  testWidgets('tab offline opens home on the Offline tab', (tester) async {
    await pumpApp(tester);

    await goTo(tester, '/?tab=offline');

    expect(find.byType(HomePage), findsOneWidget);
    expect(homeTabIndex(tester), 0);
  });

  testWidgets('tab online opens home on the Online tab', (tester) async {
    await pumpApp(tester);

    await goTo(tester, '/?tab=online');

    expect(find.byType(HomePage), findsOneWidget);
    expect(homeTabIndex(tester), 1);
  });

  testWidgets('new activity route opens the form without an id', (
    tester,
  ) async {
    await pumpApp(tester);

    await goTo(tester, '/activity/new');

    expect(
      tester.widget<ActivityFormPage>(find.byType(ActivityFormPage)).id,
      isNull,
    );
  });

  testWidgets('activity route opens the form with the numeric id', (
    tester,
  ) async {
    await pumpApp(tester);

    await goTo(tester, '/activity/42');

    expect(
      tester.widget<ActivityFormPage>(find.byType(ActivityFormPage)).id,
      42,
    );
  });

  testWidgets('settings route opens the settings page', (tester) async {
    await pumpApp(tester);

    await goTo(tester, '/settings');

    expect(find.byType(SettingsPage), findsOneWidget);
  });

  testWidgets(
    'staging settings hides the error log entry but the route still opens it',
    (tester) async {
      const staging = AppEnv(
        name: 'staging',
        appNameSuffix: ' STG',
        showDebugTools: true,
      );
      final completer = Completer<List<String>>();
      final logs = _StubLogService(
        staging,
        Directory('${tempRoot.path}/logs'),
        () => completer.future,
      );
      await pumpApp(tester, env: staging, errorLog: logs);
      await goTo(tester, '/settings');

      expect(find.text('Error logs'), findsNothing);
      routerOf(tester).go('/settings/logs');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ErrorLogPage), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppSkeletonScope), findsOneWidget);
      expect(logs.readAllCalls, 1);

      await tester.pump(const Duration(milliseconds: 100));
      expect(logs.readAllCalls, 1);

      completer.complete(['{"message":"database"}']);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppSkeletonScope), findsNothing);
      expect(find.byType(SelectableText), findsOneWidget);
      expect(
        tester.widget<SelectableText>(find.byType(SelectableText)).data,
        contains('database'),
      );
      expect(logs.readAllCalls, 1);
    },
  );

  testWidgets('empty local error log shows a clear message', (tester) async {
    const dev = AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    );
    final logs = _StubLogService(
      dev,
      Directory('${tempRoot.path}/logs'),
      () async => [],
    );
    await pumpApp(tester, env: dev, errorLog: logs);
    await goTo(tester, '/settings/logs');

    expect(find.byType(ErrorLogPage), findsOneWidget);
    expect(find.text('No errors recorded'), findsOneWidget);
  });

  testWidgets('error reading local error log shows a fallback message', (
    tester,
  ) async {
    const dev = AppEnv(
      name: 'dev',
      appNameSuffix: ' DEV',
      showDebugTools: true,
    );
    final completer = Completer<List<String>>();
    final logs = _StubLogService(
      dev,
      Directory('${tempRoot.path}/logs'),
      () => completer.future,
    );
    await pumpApp(tester, env: dev, errorLog: logs);
    routerOf(tester).go('/settings/logs');
    await tester.pump();

    completer.completeError(const FileSystemException('logs unavailable'));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorLogPage), findsOneWidget);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
  });

  testWidgets('prod settings hides the log tile and blocks its route', (
    tester,
  ) async {
    const prod = AppEnv(name: 'prod', appNameSuffix: '', showDebugTools: false);
    await pumpApp(tester, env: prod);
    await goTo(tester, '/settings');

    expect(find.text('Error logs'), findsNothing);
    await goTo(tester, '/settings/logs');
    expect(find.byType(ErrorLogPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('an unknown route falls back to the home page', (tester) async {
    await pumpApp(tester);

    await goTo(tester, '/does-not-exist');

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets(
    'a recovered camera photo reopens the form of the pending draft',
    (tester) async {
      final lost = File('${tempRoot.path}/lost.jpg')..writeAsBytesSync([1, 2]);
      when(deps.picker.retrieveLostData).thenAnswer(
        (_) async =>
            LostDataResponse(file: XFile(lost.path), type: RetrieveType.image),
      );
      await tester.runAsync(() => deps.settings.setPendingPhotoTarget(7));

      await pumpApp(tester);

      expect(
        tester.widget<ActivityFormPage>(find.byType(ActivityFormPage)).id,
        7,
      );
    },
  );

  testWidgets(
    'a recovered camera photo reopens a new form when no draft was pending',
    (tester) async {
      final lost = File('${tempRoot.path}/lost.jpg')..writeAsBytesSync([1, 2]);
      when(deps.picker.retrieveLostData).thenAnswer(
        (_) async =>
            LostDataResponse(file: XFile(lost.path), type: RetrieveType.image),
      );

      await pumpApp(tester);

      expect(
        tester.widget<ActivityFormPage>(find.byType(ActivityFormPage)).id,
        isNull,
      );
    },
  );

  testWidgets('without a lost photo the app stays on the home page', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsNothing);
  });
}
