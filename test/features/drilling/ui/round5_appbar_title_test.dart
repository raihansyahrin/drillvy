import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/camera_permission_sheet.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/pages/error_log_page.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

// Round 5 item 5: the AppBar title is vertically centred on the back or
// close button. Law: title centre dy equals the button centre dy within 1 px,
// on every AppBar page: activity form, camera permission, error log, settings.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

class _MockSettingsService extends Mock implements SettingsService {}

class _MockErrorLogService extends Mock implements ErrorLogService {}

class _MockSampleDataSeeder extends Mock implements SampleDataSeeder {}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late _MockSettingsService settings;
  late _MockErrorLogService errorLogs;
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    // Load the app font so line metrics match the device (Plus Jakarta Sans).
    final loader = FontLoader('PlusJakartaSans');
    for (final file in const [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Medium.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
    ]) {
      loader.addFont(rootBundle.load(file));
    }
    await loader.load();
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
  });

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    settings = _MockSettingsService();
    errorLogs = _MockErrorLogService();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.denied);
    when(() => errorLogs.readAll()).thenAnswer((_) async => <String>[]);
    when(() => settings.setPendingPhotoTarget(any())).thenAnswer((_) async {});
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(1));
  });

  Future<void> pumpPushed(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home route')),
        ),
        GoRoute(path: '/page', builder: (_, _) => page),
      ],
    );
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: _MockSensorService()),
          RepositoryProvider<ImageService>.value(value: images),
          RepositoryProvider<SettingsService>.value(value: settings),
          RepositoryProvider<ErrorLogService>.value(value: errorLogs),
          RepositoryProvider<SampleDataSeeder>.value(
            value: _MockSampleDataSeeder(),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.push('/page');
    await tester.pumpAndSettle();
  }

  void expectTitleCentred(WidgetTester tester, String title) {
    final titleDy = tester.getCenter(find.text(title)).dy;
    final buttonDy = tester
        .getCenter(
          find
              .descendant(
                of: find.byType(AppBar),
                matching: find.byType(IconButton),
              )
              .first,
        )
        .dy;
    expect(
      (titleDy - buttonDy).abs(),
      lessThanOrEqualTo(1),
      reason: '"$title" centre must match the back/close button centre',
    );
  }

  testWidgets('camera permission sheet title is centred in the sheet', (
    tester,
  ) async {
    await pumpPushed(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showCameraPermissionSheet(context, permanentlyDenied: true),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final titleDx = tester.getCenter(find.text(en.camera)).dx;
    final sheetDx = tester.getCenter(find.byType(CameraPermissionSheet)).dx;
    expect((titleDx - sheetDx).abs(), lessThanOrEqualTo(1));
  });

  testWidgets('error log page title is centred with the back button', (
    tester,
  ) async {
    await pumpPushed(tester, const ErrorLogPage());
    expectTitleCentred(tester, en.errorLogs);
  });

  testWidgets('settings page title sits in the body without an app bar', (
    tester,
  ) async {
    await pumpPushed(
      tester,
      BlocProvider<SettingsCubit>(
        create: (_) => SettingsCubit(settings),
        child: const SettingsPage(),
      ),
    );
    expect(find.byType(AppBar), findsNothing);
    expect(find.text(en.settings), findsWidgets);
  });

  testWidgets('activity form title is centred with the close button', (
    tester,
  ) async {
    await pumpPushed(tester, const ActivityFormPage(id: null));
    expectTitleCentred(tester, en.newActivity);
  });
}
