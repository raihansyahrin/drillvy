import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/app/router.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_workspace_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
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

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late AppDatabase db;
  late _MockImageService images;

  const tablet = Size(1280, 800);

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = AppDatabase(NativeDatabase.memory());
    images = _MockImageService();
    when(() => images.photosDir).thenReturn(
      () async => Directory.systemTemp.createTemp('router_workspace_'),
    );
    when(
      () => images.recoverLostPhoto(),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => images.deleteOrphans(any(), minAge: any(named: 'minAge')),
    ).thenAnswer((_) async {});
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(Duration.zero);
  });

  Future<void> pumpTablet(WidgetTester tester, {Size size = tablet}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await tester.runAsync(() async {
      await DrillingRepository(db).saveDraft(
        ActivityDraftModel(
          holeId: 'DH-ROUTE',
          activityDate: DateTime(2026, 12),
        ),
      );
      final settings = SettingsService(SharedPreferencesAsync());
      await settings.markLanguageChosen();
      return bootstrap(
        db: db,
        settings: settings,
        sensors: _MockSensorService(),
        images: images,
      );
    });
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }

  ActivityWorkspaceCubit workspaceOf(WidgetTester tester) => tester
      .element(find.byType(Scaffold).first)
      .read<ActivityWorkspaceCubit>();

  testWidgets(
    'going back to the list on a wide screen closes the open activity',
    (tester) async {
      await pumpTablet(tester);
      await tester.tap(find.text('DH-ROUTE'));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityFormPage), findsOneWidget);
      expect(workspaceOf(tester).state.selectedId, isNotNull);

      GoRouter.of(tester.element(find.byType(Scaffold).first)).go('/');
      await tester.pumpAndSettle();

      expect(find.byType(ActivityFormPage), findsNothing);
      expect(workspaceOf(tester).state.selectedId, isNull);

      await closeApp(tester);
    },
  );

  testWidgets(
    'the new activity button on a wide screen opens a blank form beside the list',
    (tester) async {
      await pumpTablet(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.byType(ActivityFormPage), findsOneWidget);
      expect(workspaceOf(tester).state.creatingNew, isTrue);

      await closeApp(tester);
    },
  );

  testWidgets('phone landscape shows the plain home page, not the workspace', (
    tester,
  ) async {
    await pumpTablet(tester, size: const Size(914, 411));

    expect(find.byType(ActivityWorkspacePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);

    await closeApp(tester);
  });

  testWidgets(
    'tablet landscape shows the workspace with a 360 to 440 list pane',
    (tester) async {
      await pumpTablet(tester, size: const Size(1194, 834));

      expect(find.byType(ActivityWorkspacePage), findsOneWidget);
      final listWidth = tester.getSize(find.byType(HomePage).first).width;
      expect(listWidth, inInclusiveRange(360, 440));

      await closeApp(tester);
    },
  );

  testWidgets('the settings button on the home page opens settings', (
    tester,
  ) async {
    await pumpTablet(tester);

    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.settings,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SettingsPage), findsOneWidget);

    await closeApp(tester);
  });

  testWidgets('opening the online tab by link is remembered by the workspace', (
    tester,
  ) async {
    await pumpTablet(tester, size: const Size(390, 844));
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first))
      ..go('/activity/new');
    await tester.pumpAndSettle();

    router.go('/?tab=online');
    await tester.pumpAndSettle();

    expect(workspaceOf(tester).state.tabIndex, 1);

    await closeApp(tester);
  });

  testWidgets('the router shows the home page when no workspace is provided', (
    tester,
  ) async {
    final repo = DrillingRepository(db);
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
          child: MaterialApp.router(
            routerConfig: createAppRouter(),
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  });

  testWidgets(
    'the app starts with the real device services when none are given',
    (tester) async {
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('bootstrap_real_'),
      ))!;
      addTearDown(() => directory.delete(recursive: true));
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => directory.path,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          null,
        ),
      );

      final app = await tester.runAsync(bootstrap);

      expect(app, isA<MultiRepositoryProvider>());
    },
  );
}
