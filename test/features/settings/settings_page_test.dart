import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/app/platform_adapters.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/settings/ui/widgets/language_selector_widget.dart';
import 'package:drillvy/features/settings/ui/widgets/theme_selector_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
    final photosDirectory = Directory('${tempRoot.path}/photos')
      ..createSync(recursive: true);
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
      photosDir: () async => photosDirectory,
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
    final app = (await tester.runAsync(() async {
      await warmSampleAssets();
      return bootstrap(
        db: deps.db,
        settings: deps.settings,
        sensors: deps.sensors,
        images: deps.images,
      );
    }))!;
    await tester.pumpWidget(wrap == null ? app : wrap(app));
    await tester.pumpAndSettle();
  }

  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(Scaffold).first));

  Future<void> goTo(WidgetTester tester, String location) async {
    routerOf(tester).go(location);
    await tester.pumpAndSettle();
  }

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => tempRoot.path,
        );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        );
  });

  testWidgets('settings page switches the app to dark and Indonesian', (
    tester,
  ) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');

    await tester.tap(find.byType(ThemeSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Dark'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LanguageSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Bahasa Indonesia'),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('Pengaturan'), findsWidgets);
    expect(await deps.settings.themeMode(), ThemeMode.dark);
    expect(await deps.settings.locale(), const Locale('id'));
  });

  testWidgets('fill sample data adds drafts and submitted activities', (
    tester,
  ) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill sample data'));
    await tester.pumpAndSettle();

    final repo = RepositoryProvider.of<DrillingRepository>(
      tester.element(find.byType(Scaffold).first),
    );
    final drafts = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.draft).first,
    );
    final submitted = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.submitted).first,
    );
    // Sample set: 17 records spread over a year, 8 of them submitted.
    expect(drafts, hasLength(9));
    expect(submitted, hasLength(8));
  });

  testWidgets('show guide again resets the coachmark flags', (tester) async {
    await tester.runAsync(() => deps.settings.markCoachmarkSeen('home'));
    await pumpApp(tester);
    await goTo(tester, '/settings');

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show guide again'));
    await tester.pumpAndSettle();

    final seen = await tester.runAsync(
      () => deps.settings.coachmarkSeen('home'),
    );
    expect(seen, isFalse);
  });

  testWidgets('settings title matches the Home title style', (tester) async {
    await pumpApp(tester);
    await goTo(tester, '/');
    final homeStyle = tester.widget<Text>(find.text('Activities').first).style;

    await goTo(tester, '/settings');
    final settingsStyle = tester
        .widget<Text>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.text('Settings'),
          ),
        )
        .style;

    expect(settingsStyle, homeStyle);
  });

  testWidgets('settings has hero card and no error logs entry', (tester) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');

    expect(find.text('Error logs'), findsNothing);
    expect(find.text('Drillvy'), findsOneWidget);
    expect(find.text('Offline drilling activity logger'), findsOneWidget);
    expect(find.text('Version 1.0.0 (1)'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/brand/logo.png',
      ),
      findsOneWidget,
    );
  });

  testWidgets('settings fits 320 dp width at 200% text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpApp(tester);
    await goTo(tester, '/settings');

    expect(tester.takeException(), isNull);
    expect(find.text('Drillvy'), findsOneWidget);
  });

  testWidgets('help and developer actions are list rows with labels', (
    tester,
  ) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('Show guide again'), findsOneWidget);
    expect(find.text('Fill sample data'), findsOneWidget);
    expect(find.text('Remove all sample data'), findsOneWidget);
    expect(find.bySemanticsLabel('Remove all sample data'), findsOneWidget);
  });

  testWidgets('remove sample data deletes only sample rows after confirm', (
    tester,
  ) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');
    final repo = RepositoryProvider.of<DrillingRepository>(
      tester.element(find.byType(Scaffold).first),
    );
    await tester.runAsync(
      () => repo.saveDraft(const ActivityDraftModel(holeId: 'MANUAL-1')),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill sample data'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remove all sample data'));
    await tester.pumpAndSettle();
    expect(find.text('Remove sample data?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Remove all sample data'),
      ),
    );
    await tester.pumpAndSettle();

    final drafts = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.draft).first,
    );
    final submitted = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.submitted).first,
    );
    expect(drafts!.map((d) => d.holeId), ['MANUAL-1']);
    expect(submitted, isEmpty);
  });

  testWidgets('cancel in the remove dialog deletes nothing', (tester) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fill sample data'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Remove all sample data'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();

    final repo = RepositoryProvider.of<DrillingRepository>(
      tester.element(find.byType(Scaffold).first),
    );
    final drafts = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.draft).first,
    );
    final submitted = await tester.runAsync(
      () => repo.watchByStatus(RecordStatus.submitted).first,
    );
    expect(drafts, hasLength(9));
    expect(submitted, hasLength(8));
  });

  testWidgets('hero tile uses the app icon radial glow on a black base', (
    tester,
  ) async {
    await pumpApp(tester);
    await goTo(tester, '/settings');

    final tile = tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .singleWhere((d) => d.gradient is RadialGradient);
    final glow = tile.gradient! as RadialGradient;
    expect(glow.center, Alignment.topLeft);
    expect(glow.radius, 1.2);
    expect(glow.colors, [
      AppTokens.light.primary.withValues(alpha: 0.45),
      const Color(0xFF000000),
    ]);
    expect(tile.borderRadius, BorderRadius.circular(18));
  });
}
