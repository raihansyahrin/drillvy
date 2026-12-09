import 'package:drillvy/core/config/app_env.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/theme/app_theme.dart';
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

// Layout matrix: renders the real screens at many device sizes, text scales,
// locales and themes. Any RenderFlex overflow or other framework exception
// fails the case, and the test name says where it happened.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

class _MockSeeder extends Mock implements SampleDataSeeder {}

enum _Screen {
  homeList,
  homeGrid,
  homeEmpty,
  formTop,
  formBottom,
  detail,
  settings,
}

typedef _Device = ({String name, double w, double h, double dpr});

typedef _Variant = ({String locale, bool dark, double scale});

const _devices = <_Device>[
  (name: 'iPhone SE', w: 375, h: 667, dpr: 2),
  (name: 'iPhone 15', w: 393, h: 852, dpr: 3),
  (name: 'iPhone 15 Pro Max', w: 430, h: 932, dpr: 3),
  (name: 'Galaxy A50', w: 411, h: 890, dpr: 2.625),
  (name: 'Small Android', w: 360, h: 640, dpr: 2),
  (name: 'Pixel Fold narrow', w: 280, h: 653, dpr: 2),
  (name: 'iPad mini', w: 744, h: 1133, dpr: 2),
  (name: 'iPad Pro 11', w: 834, h: 1194, dpr: 2),
  (name: 'iPad Pro 12.9', w: 1024, h: 1366, dpr: 2),
  (name: 'Tablet landscape A', w: 1194, h: 834, dpr: 2),
  (name: 'Tablet landscape B', w: 1366, h: 1024, dpr: 2),
  (name: 'Phone landscape A', w: 852, h: 393, dpr: 3),
  (name: 'Phone landscape B', w: 890, h: 411, dpr: 2.625),
];

// Every device gets English light at text 1.0 and 2.0. Indonesian dark is
// added at both scales too, so each locale and theme meets each size.
const _variants = <_Variant>[
  (locale: 'en', dark: false, scale: 1),
  (locale: 'en', dark: false, scale: 2),
  (locale: 'id', dark: true, scale: 1),
  (locale: 'id', dark: true, scale: 2),
];

const _screens = <_Screen, String>{
  _Screen.homeList: 'Home list',
  _Screen.homeGrid: 'Home grid',
  _Screen.homeEmpty: 'Home empty',
  _Screen.formTop: 'Form top',
  _Screen.formBottom: 'Form bottom',
  _Screen.detail: 'Detail read-only',
  _Screen.settings: 'Settings',
};

final _now = DateTime(2026, 12, 8, 10, 30);

DrillingActivityModel _activity({
  required int id,
  required RecordStatus status,
  String holeId = 'DH-101',
  WorkStatus workStatus = WorkStatus.complete,
  bool withSensors = false,
}) {
  final reading = SensorReadingModel(
    x: 1.2,
    y: 2.3,
    z: 9.5,
    stdDev: 0.04,
    capturedAt: _now,
  );
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: DateTime(2026, 12, 8),
    workStatus: workStatus,
    photoPath: null,
    accelerometer: withSensors ? reading : null,
    gyroscope: withSensors ? reading : null,
    recordStatus: status,
    createdAt: _now,
    updatedAt: _now,
    submittedAt: status == RecordStatus.submitted ? _now : null,
  );
}

final _drafts = [
  _activity(id: 1, status: RecordStatus.draft, withSensors: true),
  _activity(
    id: 2,
    status: RecordStatus.draft,
    holeId: 'DH-102',
    workStatus: WorkStatus.notComplete,
  ),
  _activity(id: 3, status: RecordStatus.draft, holeId: 'DH-103'),
];

final _submitted = [
  _activity(id: 4, status: RecordStatus.submitted, withSensors: true),
  _activity(id: 5, status: RecordStatus.submitted, holeId: 'DH-104'),
];

void main() {
  setUpAll(() {
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(
      SensorReadingModel(x: 0, y: 0, z: 0, stdDev: 0, capturedAt: _now),
    );
  });

  // One case per screen, device and variant. Names say where a failure is.
  for (final screen in _Screen.values) {
    for (final device in _devices) {
      for (final v in _variants) {
        final label =
            '${_screens[screen]} · ${device.name} '
            '(${device.w.toInt()}x${device.h.toInt()}) · '
            'text ${v.scale} · ${v.locale} · ${v.dark ? 'dark' : 'light'}';
        testWidgets(label, (tester) async {
          await _pumpScreen(tester, screen, device, v);
          expect(tester.takeException(), isNull);
          // A blank or error route must not pass silently.
          expect(_contentFinder(screen), findsWidgets);
        });
      }
    }
  }
}

Finder _contentFinder(_Screen screen) => switch (screen) {
  _Screen.homeList || _Screen.homeGrid => find.text('DH-101'),
  _Screen.homeEmpty => find.byType(HomePage),
  _Screen.formTop ||
  _Screen.formBottom ||
  _Screen.detail => find.byType(ActivityFormPage),
  _Screen.settings => find.byType(SettingsPage),
};

Future<void> _pumpScreen(
  WidgetTester tester,
  _Screen screen,
  _Device device,
  _Variant v,
) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final settings = SettingsService(SharedPreferencesAsync());
  await settings.setGridLayout(screen == _Screen.homeGrid);

  final repo = _MockDrillingRepository();
  final images = _MockImageService();
  final sensors = _MockSensorService();
  final seeder = _MockSeeder();
  when(() => repo.watchByStatus(RecordStatus.draft)).thenAnswer(
    (_) => Stream.value(
      screen == _Screen.homeEmpty ? const <DrillingActivityModel>[] : _drafts,
    ),
  );
  when(() => repo.watchByStatus(RecordStatus.submitted)).thenAnswer(
    (_) => Stream.value(
      screen == _Screen.homeEmpty
          ? const <DrillingActivityModel>[]
          : _submitted,
    ),
  );
  when(
    () => repo.getById(4),
  ).thenAnswer((_) async => DataSuccess(_submitted.first));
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

  // Real pixel size is logical size times device pixel ratio.
  tester.view.physicalSize = Size(device.w * device.dpr, device.h * device.dpr);
  tester.view.devicePixelRatio = device.dpr;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = v.scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final initial = switch (screen) {
    _Screen.homeList || _Screen.homeGrid || _Screen.homeEmpty => '/',
    _Screen.formTop || _Screen.formBottom => '/activity/new',
    _Screen.detail => '/activity/4',
    _Screen.settings => '/settings',
  };
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomePage()),
      GoRoute(
        path: '/activity/new',
        builder: (_, _) => const ActivityFormPage(),
      ),
      GoRoute(
        path: '/activity/:id',
        builder: (_, state) =>
            ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => SettingsPage(
          env: const AppEnv(
            name: 'dev',
            appNameSuffix: '',
            showDebugTools: true,
          ),
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider<DrillingRepository>.value(value: repo),
        RepositoryProvider<SensorService>.value(value: sensors),
        RepositoryProvider<ImageService>.value(value: images),
        RepositoryProvider<SettingsService>.value(value: settings),
        RepositoryProvider<SampleDataSeeder>.value(value: seeder),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<DraftListCubit>(
            create: (_) => DraftListCubit(repo, images)..start(),
          ),
          BlocProvider<SubmittedListCubit>(
            create: (_) => SubmittedListCubit(repo, images)..start(),
          ),
          BlocProvider<SettingsCubit>(create: (_) => SettingsCubit(settings)),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: v.dark ? AppTheme.dark() : AppTheme.light(),
          locale: Locale(v.locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  if (screen == _Screen.formBottom) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -5000));
    await tester.pumpAndSettle();
  }
}
