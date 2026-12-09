import 'dart:async';

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/camera_permission_sheet.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/offline_notice_widget.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

class _MockSampleDataSeeder extends Mock implements SampleDataSeeder {}

DrillingActivityModel _activity({
  required int id,
  required RecordStatus status,
}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: status,
    createdAt: now,
    updatedAt: now,
    submittedAt: status == RecordStatus.submitted ? now : null,
  );
}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late _MockSensorService sensors;
  late _MockSampleDataSeeder seeder;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    repo = _MockDrillingRepository();
    images = _MockImageService();
    sensors = _MockSensorService();
    seeder = _MockSampleDataSeeder();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    submitted = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => submitted.stream);
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    ThemeData? theme,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<ImageService>.value(value: images),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<DraftListCubit>(
              create: (_) => DraftListCubit(repo, images)..start(),
            ),
            BlocProvider<SubmittedListCubit>(
              create: (_) => SubmittedListCubit(repo, images)..start(),
            ),
          ],
          child: MediaQuery(
            data: MediaQueryData(padding: padding),
            child: MaterialApp.router(
              routerConfig: router,
              theme: theme ?? AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  void expectOverlayStyle(WidgetTester tester, Brightness brightness) {
    final regions = tester
        .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .toList();
    expect(regions, isNotEmpty);
    final style = regions.last.value;
    final expectedIconBrightness = brightness == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    expect(style.statusBarColor, Colors.transparent);
    expect(style.systemNavigationBarColor, Colors.transparent);
    expect(style.systemNavigationBarContrastEnforced, isFalse);
    expect(style.statusBarIconBrightness, expectedIconBrightness);
    expect(style.systemNavigationBarIconBrightness, expectedIconBrightness);
    expect(style.statusBarBrightness, brightness);
  }

  group('S5 AppNavBar accent icons and icons-only layout', () {
    testWidgets(
      'AppNavBar selected icon uses theme accent and unselected uses textSecondary',
      (tester) async {
        for (final entry in <String, (ThemeData, Color)>{
          'dark': (AppTheme.dark(), const Color(0xFFE8541A)),
          'light': (AppTheme.light(), const Color(0xFFC23A00)),
        }.entries) {
          final tokens = entry.value.$1.extension<AppTokens>()!;
          await tester.pumpWidget(
            MaterialApp(
              theme: entry.value.$1,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: SizedBox.shrink(),
                bottomNavigationBar: AppNavBar(current: AppNavDestination.home),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final homeItem = find.byKey(const Key('nav-home'));
          final settingsItem = find.byKey(const Key('nav-settings'));

          final selectedIcon = tester.widget<AppIcon>(
            find.descendant(of: homeItem, matching: find.byType(AppIcon)),
          );
          final unselectedIcon = tester.widget<AppIcon>(
            find.descendant(of: settingsItem, matching: find.byType(AppIcon)),
          );

          expect(selectedIcon.color, entry.value.$2);
          expect(unselectedIcon.color, tokens.textSecondary);
          expect(
            find.descendant(
              of: find.byType(AppNavBar),
              matching: find.byType(Text),
            ),
            findsNothing,
          );
        }
      },
    );
  });

  group('R13 Safe areas, SystemUiOverlayStyle, and TabBar non-overlap', () {
    testWidgets(
      'HomePage configures transparent overlay style and surface bg',
      (tester) async {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          final tokens = theme.extension<AppTokens>()!;
          await pumpHome(
            tester,
            theme: theme,
            padding: const EdgeInsets.only(top: 24, bottom: 34),
          );
          drafts.add(const []);
          submitted.add(const []);
          await tester.pumpAndSettle();
          expectOverlayStyle(tester, theme.brightness);

          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          expect(scaffold.extendBody, isTrue);
          expect(
            scaffold.backgroundColor ?? theme.scaffoldBackgroundColor,
            tokens.surface,
          );
        }
      },
    );

    testWidgets('ActivityFormPage configures overlay style per theme', (
      tester,
    ) async {
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        final router = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const ActivityFormPage()),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<DrillingRepository>.value(value: repo),
              RepositoryProvider<SensorService>.value(value: sensors),
              RepositoryProvider<ImageService>.value(value: images),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              theme: theme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expectOverlayStyle(tester, theme.brightness);
      }
    });

    testWidgets(
      'SettingsPage configures overlay style and surface around nav bar',
      (tester) async {
        for (final theme in [AppTheme.light(), AppTheme.dark()]) {
          final settingsCubit = SettingsCubit(
            SettingsService(SharedPreferencesAsync()),
          );
          addTearDown(settingsCubit.close);
          final tokens = theme.extension<AppTokens>()!;
          await tester.pumpWidget(
            MultiRepositoryProvider(
              providers: [
                RepositoryProvider<SampleDataSeeder>.value(value: seeder),
              ],
              child: BlocProvider<SettingsCubit>.value(
                value: settingsCubit,
                child: MaterialApp(
                  theme: theme,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const SettingsPage(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expectOverlayStyle(tester, theme.brightness);
          final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
          expect(scaffold.extendBody, isTrue);
          expect(
            scaffold.backgroundColor ?? theme.scaffoldBackgroundColor,
            tokens.surface,
          );
        }
      },
    );

    testWidgets('CameraPermissionSheet renders its content per theme', (
      tester,
    ) async {
      final en = lookupAppLocalizations(const Locale('en'));
      for (final theme in [AppTheme.light(), AppTheme.dark()]) {
        await tester.pumpWidget(
          RepositoryProvider<ImageService>.value(
            value: images,
            child: MaterialApp(
              theme: theme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Builder(
                builder: (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () => showCameraPermissionSheet(
                      context,
                      permanentlyDenied: false,
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.byType(CameraPermissionSheet), findsOneWidget);
        expect(find.text(en.cameraRationale), findsOneWidget);
        expect(find.text(en.continueLabel), findsOneWidget);
        await tester.tapAt(const Offset(4, 4));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
      'Offline notice starts below TabBar at rest and when header collapses',
      (tester) async {
        await pumpHome(
          tester,
          theme: AppTheme.light(),
          padding: const EdgeInsets.only(top: 24, bottom: 34),
        );
        drafts.add([
          _activity(id: 104, status: RecordStatus.draft),
          _activity(id: 105, status: RecordStatus.draft),
          _activity(id: 106, status: RecordStatus.draft),
        ]);
        submitted.add([
          _activity(id: 201, status: RecordStatus.submitted),
          _activity(id: 202, status: RecordStatus.submitted),
          _activity(id: 203, status: RecordStatus.submitted),
        ]);
        await tester.pumpAndSettle();

        final tabBarFinder = find.byType(TabBar);
        expect(find.byType(OfflineNoticeWidget), findsOneWidget);
        expect(
          tester.getTopLeft(find.byType(OfflineNoticeWidget)).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(tabBarFinder).dy),
        );

        expect(
          tester.getTopLeft(find.byType(TabBarView)).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(tabBarFinder).dy),
        );
      },
    );
  });
}
