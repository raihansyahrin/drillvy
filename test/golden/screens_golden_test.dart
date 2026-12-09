// Golden tests for the real screens at phone and tablet sizes.
// Run `tool/update_goldens.sh` to write PNGs, then `flutter test test/golden`.
// Data is fixed (no DateTime.now) so the PNGs do not change between runs.
import 'dart:async';

import 'package:drillvy/core/config/app_env.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'golden_support.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

class _MockSeeder extends Mock implements SampleDataSeeder {}

final _fixedNow = DateTime(2026, 12, 8, 10, 30);

SensorReadingModel _reading(double x, double y, double z, double sd) =>
    SensorReadingModel(x: x, y: y, z: z, stdDev: sd, capturedAt: _fixedNow);

DrillingActivityModel _record({
  required int id,
  required RecordStatus status,
  String holeId = 'DH-001',
  WorkStatus workStatus = WorkStatus.complete,
  bool withSensors = true,
}) {
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: DateTime(2026, 12, 8),
    workStatus: workStatus,
    photoPath: null,
    accelerometer: withSensors ? _reading(0.1, 9.8, 0.15, 0.04) : null,
    gyroscope: withSensors ? _reading(0.001, 0.002, 0.003, 0.01) : null,
    recordStatus: status,
    createdAt: _fixedNow,
    updatedAt: _fixedNow,
    submittedAt: status == RecordStatus.submitted ? _fixedNow : null,
  );
}

final _draftA = _record(id: 1, status: RecordStatus.draft, holeId: 'DH-001');
final _draftB = _record(
  id: 2,
  status: RecordStatus.draft,
  holeId: 'DH-002',
  workStatus: WorkStatus.notComplete,
  withSensors: false,
);
final _sent = _record(id: 3, status: RecordStatus.submitted, holeId: 'DH-003');

const _devEnv = AppEnv(name: 'dev', appNameSuffix: '', showDebugTools: true);

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late _MockSensorService sensors;
  late _MockSeeder seeder;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(_draftA);
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(_reading(0, 0, 0, 0));
  });

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repo = _MockDrillingRepository();
    images = _MockImageService();
    sensors = _MockSensorService();
    seeder = _MockSeeder();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    submitted = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => submitted.stream);
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(_draftA));
    when(() => repo.getById(3)).thenAnswer((_) async => DataSuccess(_sent));
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  /// Providers used by the home and form screens.
  Widget withDrillingProviders({
    required Widget child,
    SettingsService? settings,
  }) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<DrillingRepository>.value(value: repo),
        RepositoryProvider<SensorService>.value(value: sensors),
        RepositoryProvider<ImageService>.value(value: images),
        if (settings != null)
          RepositoryProvider<SettingsService>.value(value: settings),
      ],
      child: child,
    );
  }

  Widget homeApp({
    required Brightness brightness,
    required Locale locale,
    SettingsService? settings,
  }) {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomePage()),
        GoRoute(
          path: '/activity/:id',
          builder: (_, s) =>
              ActivityFormPage(id: int.parse(s.pathParameters['id']!)),
        ),
        GoRoute(
          path: '/activity/new',
          builder: (_, _) => const ActivityFormPage(),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: SizedBox()),
        ),
      ],
    );
    return withDrillingProviders(
      settings: settings,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<DraftListCubit>(
            create: (_) => DraftListCubit(repo, images)..start(),
          ),
          BlocProvider<SubmittedListCubit>(
            create: (_) => SubmittedListCubit(repo, images)..start(),
          ),
        ],
        child: goldenRouterApp(
          router: router,
          brightness: brightness,
          locale: locale,
        ),
      ),
    );
  }

  Widget formApp({required String location, required Brightness brightness}) {
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        GoRoute(
          path: '/activity/:id',
          builder: (_, s) =>
              ActivityFormPage(id: int.parse(s.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, s) =>
                  ActivityFormPage(id: int.parse(s.pathParameters['id']!)),
            ),
          ],
        ),
      ],
    );
    return withDrillingProviders(
      child: goldenRouterApp(
        router: router,
        brightness: brightness,
        locale: const Locale('id'),
      ),
    );
  }

  Future<void> pumpHomeTab(
    WidgetTester tester, {
    required GoldenDevice device,
    required Brightness brightness,
    required Locale locale,
    List<DrillingActivityModel> draftItems = const [],
    List<DrillingActivityModel> submittedItems = const [],
    bool grid = false,
  }) async {
    setGoldenDevice(tester, device);
    late SettingsService settings;
    if (grid) {
      settings = SettingsService(SharedPreferencesAsync());
      await settings.setGridLayout(true);
    }
    await tester.pumpWidget(
      homeApp(
        brightness: brightness,
        locale: locale,
        settings: grid ? settings : null,
      ),
    );
    drafts.add(draftItems);
    submitted.add(submittedItems);
    await settleFrames(tester);
  }

  // Offline tab: two drafts. Online tab holds the submitted record.
  // Home list is the first screen a user sees.
  for (final brightness in Brightness.values) {
    for (final device in [galaxyA50, iphoneSe, ipadPro11, tabletLandscape]) {
      testWidgets('home list ${device.name} ${brightness.name}', (
        tester,
      ) async {
        await pumpHomeTab(
          tester,
          device: device,
          brightness: brightness,
          locale: const Locale('id'),
          draftItems: [_draftA, _draftB],
          submittedItems: [_sent],
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('home_list_id', device, brightness)),
        );
      });
    }
  }

  // English is required for the home list on the Galaxy A50 only.
  for (final brightness in Brightness.values) {
    testWidgets('home list en galaxy_a50 ${brightness.name}', (tester) async {
      await pumpHomeTab(
        tester,
        device: galaxyA50,
        brightness: brightness,
        locale: const Locale('en'),
        draftItems: [_draftA, _draftB],
        submittedItems: [_sent],
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(goldenName('home_list_en', galaxyA50, brightness)),
      );
    });
  }

  for (final brightness in Brightness.values) {
    for (final device in [galaxyA50, iphoneSe]) {
      testWidgets('home grid ${device.name} ${brightness.name}', (
        tester,
      ) async {
        await pumpHomeTab(
          tester,
          device: device,
          brightness: brightness,
          locale: const Locale('id'),
          draftItems: [_draftA, _draftB],
          grid: true,
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('home_grid_id', device, brightness)),
        );
      });

      testWidgets('home empty ${device.name} ${brightness.name}', (
        tester,
      ) async {
        await pumpHomeTab(
          tester,
          device: device,
          brightness: brightness,
          locale: const Locale('id'),
        );
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('home_empty_id', device, brightness)),
        );
      });
    }
  }

  for (final brightness in Brightness.values) {
    for (final device in [galaxyA50, iphoneSe]) {
      testWidgets('form top ${device.name} ${brightness.name}', (tester) async {
        setGoldenDevice(tester, device);
        await tester.pumpWidget(
          formApp(location: '/activity/1/edit', brightness: brightness),
        );
        await settleFrames(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('form_top_id', device, brightness)),
        );
      });

      testWidgets('form bottom ${device.name} ${brightness.name}', (
        tester,
      ) async {
        setGoldenDevice(tester, device);
        await tester.pumpWidget(
          formApp(location: '/activity/1/edit', brightness: brightness),
        );
        await settleFrames(tester);
        final scrollable = find.byType(Scrollable).first;
        await tester.fling(scrollable, const Offset(0, -5000), 10000);
        await settleFrames(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('form_bottom_id', device, brightness)),
        );
      });
    }
  }

  for (final brightness in Brightness.values) {
    for (final device in [galaxyA50, iphoneSe]) {
      testWidgets('detail submitted ${device.name} ${brightness.name}', (
        tester,
      ) async {
        setGoldenDevice(tester, device);
        await tester.pumpWidget(
          formApp(location: '/activity/3', brightness: brightness),
        );
        await settleFrames(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('detail_id', device, brightness)),
        );
      });

      testWidgets('settings ${device.name} ${brightness.name}', (tester) async {
        setGoldenDevice(tester, device);
        await tester.pumpWidget(
          RepositoryProvider<SampleDataSeeder>.value(
            value: seeder,
            child: BlocProvider(
              create: (_) =>
                  SettingsCubit(SettingsService(SharedPreferencesAsync())),
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: themeFor(brightness),
                locale: const Locale('id'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: SettingsPage(env: _devEnv),
              ),
            ),
          ),
        );
        await settleFrames(tester);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(goldenName('settings_id', device, brightness)),
        );
      });
    }
  }
}
