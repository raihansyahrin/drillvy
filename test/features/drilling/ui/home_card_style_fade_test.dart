import 'dart:async';

import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

class _MockSampleDataSeeder extends Mock implements SampleDataSeeder {}

bool _hasRadialOrangeGlow(WidgetTester tester, AppTokens tokens) {
  for (final element in find.byType(DecoratedBox).evaluate()) {
    final dec = (element.widget as DecoratedBox).decoration;
    if (dec is BoxDecoration && dec.gradient is RadialGradient) {
      final gradient = dec.gradient! as RadialGradient;
      if (gradient.colors.isNotEmpty &&
          gradient.colors.first == tokens.headerFadeStart) {
        return true;
      }
    }
  }
  return false;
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
    when(() => repo.getById(any())).thenAnswer(
      (_) async => const DataFailed(AppFailure(FailureCode.notFound)),
    );
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  group('S1 Radial orange header glow and S6 Settings cards', () {
    testWidgets('HomePage renders radial orange glow in dark and light', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
      );
      addTearDown(router.dispose);

      for (final theme in [AppTheme.dark(), AppTheme.light()]) {
        final tokens = theme.extension<AppTokens>()!;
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
                routerConfig: router,
                theme: theme,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
              ),
            ),
          ),
        );
        await tester.pump();
        drafts.add(const []);
        submitted.add(const []);
        await tester.pumpAndSettle();

        expect(_hasRadialOrangeGlow(tester, tokens), isTrue);
      }
    });

    testWidgets('ActivityFormPage renders radial orange glow', (tester) async {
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
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(_hasRadialOrangeGlow(tester, AppTokens.dark), isTrue);
    });

    testWidgets('SettingsPage uses radial glow and radius 24 grouped cards', (
      tester,
    ) async {
      final settingsCubit = SettingsCubit(
        SettingsService(SharedPreferencesAsync()),
      );
      addTearDown(settingsCubit.close);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<SampleDataSeeder>.value(value: seeder),
          ],
          child: BlocProvider<SettingsCubit>.value(
            value: settingsCubit,
            child: MaterialApp(
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const SettingsPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(_hasRadialOrangeGlow(tester, AppTokens.dark), isTrue);

      final hasRadius24Card = find
          .byType(DecoratedBox)
          .evaluate()
          .map((e) => (e.widget as DecoratedBox).decoration)
          .whereType<BoxDecoration>()
          .any(
            (d) =>
                d.color == AppTokens.dark.surfaceRaised &&
                d.borderRadius == BorderRadius.circular(24),
          );
      expect(hasRadius24Card, isTrue);
    });
  });
}
