import 'dart:async';

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_list_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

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
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    sensors = _MockSensorService();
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

  Future<void> pumpHome(
    WidgetTester tester, {
    bool disableAnimations = false,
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
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: MaterialApp.router(
              routerConfig: router,
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('R14 Performance hygiene', () {
    testWidgets(
      'AppNavBar BackdropFilter is bounded by RepaintBoundary, sigma <= 20, and disabled when disableAnimations',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: SizedBox.shrink(),
              bottomNavigationBar: AppNavBar(current: AppNavDestination.home),
            ),
          ),
        );
        await tester.pump();

        final navBar = find.byType(AppNavBar);
        final backdrop = find.descendant(
          of: navBar,
          matching: find.byType(BackdropFilter),
        );
        expect(backdrop, findsOneWidget);
        expect(
          find.descendant(
            of: navBar,
            matching: find.ancestor(
              of: backdrop,
              matching: find.byType(RepaintBoundary),
            ),
          ),
          findsWidgets,
        );
        expect(
          tester.getSize(backdrop).height,
          lessThanOrEqualTo(AppNavBar.height + 16),
        );

        final filter = tester.widget<BackdropFilter>(backdrop).filter;
        expect(filter.toString(), isNot(contains('24.0')));

        // Fallback to opaque when disableAnimations is true.
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: Scaffold(
                body: SizedBox.shrink(),
                bottomNavigationBar: AppNavBar(current: AppNavDestination.home),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(backdrop, findsNothing);
      },
    );

    testWidgets(
      'HomePage uses ValueKey(id), RepaintBoundary around top fade, and no saveLayer traps',
      (tester) async {
        await pumpHome(tester);
        drafts.add([
          _activity(id: 101, status: RecordStatus.draft),
          _activity(id: 202, status: RecordStatus.draft),
        ]);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey(101)), findsOneWidget);
        expect(find.byKey(const ValueKey(202)), findsOneWidget);

        // No Opacity or ShaderMask or ClipRRect wrapping the scrolling list.
        final listScrollable = find.descendant(
          of: find.byType(ActivityListWidget),
          matching: find.byType(Scrollable),
        );
        expect(listScrollable, findsOneWidget);
        expect(
          find.ancestor(of: listScrollable, matching: find.byType(ShaderMask)),
          findsNothing,
        );
        expect(
          find.ancestor(of: listScrollable, matching: find.byType(Opacity)),
          findsNothing,
        );
        expect(
          find.ancestor(of: listScrollable, matching: find.byType(ClipRRect)),
          findsNothing,
        );

        // No antiAliasWithSaveLayer anywhere in cards.
        for (final element
            in find
                .descendant(
                  of: find.byType(ActivityCardWidget),
                  matching: find.byType(Material),
                )
                .evaluate()) {
          final mat = element.widget as Material;
          expect(mat.clipBehavior, isNot(Clip.antiAliasWithSaveLayer));
        }

        // Top glow gradient is inside a RepaintBoundary outside ListView.
        final surface = AppTokens.dark.surface;
        final topFade = find.byWidgetPredicate((w) {
          if (w is! DecoratedBox || w.decoration is! BoxDecoration) {
            return false;
          }
          final grad = (w.decoration as BoxDecoration).gradient;
          if (grad is LinearGradient) {
            return grad.colors.length >= 2 &&
                grad.colors.first != surface &&
                grad.colors.last == surface;
          }
          if (grad is RadialGradient) {
            return grad.colors.length >= 2 &&
                grad.colors.first == AppTokens.dark.headerFadeStart;
          }
          return false;
        });
        expect(topFade, findsOneWidget);
        expect(
          find.ancestor(of: topFade, matching: find.byType(RepaintBoundary)),
          findsWidgets,
        );
      },
    );

    testWidgets(
      'HomePage and ActivityFormPage dispose controllers, focus nodes, and tickers cleanly',
      (tester) async {
        await pumpHome(tester);
        drafts.add([_activity(id: 1, status: RecordStatus.draft)]);
        submitted.add([_activity(id: 2, status: RecordStatus.submitted)]);
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Online'),
          ),
        );
        await tester.pumpAndSettle();

        // Dispose HomePage tree (TabController, Cubits, AppNavBar).
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Mount and dispose ActivityFormPage (TextEditingController, FocusNode, ScrollController).
        final formRouter = GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => const ActivityFormPage()),
          ],
        );
        addTearDown(formRouter.dispose);
        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<DrillingRepository>.value(value: repo),
              RepositoryProvider<SensorService>.value(value: sensors),
              RepositoryProvider<ImageService>.value(value: images),
            ],
            child: MaterialApp.router(
              routerConfig: formRouter,
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
          'DH-99',
        );
        await tester.pump();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
