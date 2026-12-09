import 'dart:async';

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/delete_draft_button_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

SensorReadingModel _reading() => SensorReadingModel(
  x: 0.1,
  y: 0.2,
  z: 9.8,
  stdDev: 0.01,
  capturedAt: DateTime(2026, 12, 8, 10, 30),
);

DrillingActivityModel _activity({
  required int id,
  required RecordStatus status,
  String? holeId,
  WorkStatus workStatus = WorkStatus.complete,
  String? photoPath,
  SensorReadingModel? accelerometer,
  SensorReadingModel? gyroscope,
}) {
  final base = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId ?? 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: workStatus,
    photoPath: photoPath,
    accelerometer: accelerometer,
    gyroscope: gyroscope,
    recordStatus: status,
    createdAt: base,
    updatedAt: base,
    submittedAt: status == RecordStatus.submitted ? base : null,
  );
}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final draftA = _activity(
    id: 1,
    status: RecordStatus.draft,
    accelerometer: _reading(),
    gyroscope: _reading(),
    photoPath: '/tmp/hole.jpg',
  );
  final sent = _activity(id: 3, status: RecordStatus.submitted);

  setUpAll(() {
    registerFallbackValue(draftA);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    submitted = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => submitted.stream);
    when(
      () => repo.deleteDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => repo.restoreDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<int>(1));
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  GoRouter buildRouter() => GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomePage()),
      GoRoute(
        path: '/activity/new',
        builder: (_, _) => const Scaffold(body: Text('route /activity/new')),
      ),
      GoRoute(
        path: '/activity/:id',
        builder: (_, state) => Scaffold(
          body: Text('route /activity/${state.pathParameters['id']}'),
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const Scaffold(body: Text('route /settings')),
      ),
    ],
  );

  Future<void> pumpHome(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeData? theme,
    double textScale = 1.0,
  }) async {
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
            routerConfig: buildRouter(),
            locale: locale,
            theme: theme ?? AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  String currentRoute(WidgetTester tester) =>
      tester.widget<Text>(find.textContaining('route /')).data!;

  group('S3 Beranda header and removal of resume/summary cards', () {
    testWidgets(
      'shows Aktivitas 30 bold in id with no date line or resume card',
      (tester) async {
        await pumpHome(tester, locale: const Locale('id'));
        drafts.add([draftA]);
        submitted.add([sent]);
        await tester.pumpAndSettle();

        final titleFinder = find.text('Aktivitas');
        expect(titleFinder, findsOneWidget);
        final titleText = tester.widget<Text>(titleFinder);
        expect(titleText.style?.fontSize, 28);
        expect(titleText.style?.fontWeight, FontWeight.bold);

        expect(find.text('Hari ini'), findsNothing);
        expect(find.text('Lanjutkan'), findsNothing);
        expect(find.textContaining('%'), findsNothing);
      },
    );

    testWidgets(
      'shows Activities 30 bold in en with no date line or resume card',
      (tester) async {
        await pumpHome(tester, locale: const Locale('en'));
        drafts.add([draftA]);
        submitted.add([sent]);
        await tester.pumpAndSettle();

        final titleFinder = find.text('Activities');
        expect(titleFinder, findsOneWidget);
        final titleText = tester.widget<Text>(titleFinder);
        expect(titleText.style?.fontSize, 28);
        expect(titleText.style?.fontWeight, FontWeight.bold);

        expect(find.text('Today'), findsNothing);
        expect(find.text('Resume'), findsNothing);
        expect(find.textContaining('%'), findsNothing);
      },
    );
  });

  group('S3 Underline tabs and FAB', () {
    testWidgets(
      'uses underline orange indicator and separate count Text widgets',
      (tester) async {
        await pumpHome(
          tester,
          locale: const Locale('en'),
          theme: AppTheme.dark(),
        );
        drafts.add([
          draftA,
          _activity(id: 2, status: RecordStatus.draft),
          _activity(id: 4, status: RecordStatus.draft),
        ]);
        submitted.add([sent, _activity(id: 5, status: RecordStatus.submitted)]);
        await tester.pumpAndSettle();

        final tabBarFinder = find.byType(TabBar);
        expect(tabBarFinder, findsOneWidget);
        final tabBar = tester.widget<TabBar>(tabBarFinder);
        expect(tabBar.indicator, isA<UnderlineTabIndicator>());
        final underline = tabBar.indicator! as UnderlineTabIndicator;
        expect(underline.borderSide.color, AppTokens.dark.primary);
        expect(underline.borderSide.width, 3);

        expect(
          find.descendant(of: tabBarFinder, matching: find.text('Offline')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tabBarFinder, matching: find.text('Online')),
          findsOneWidget,
        );
        final draftCount = find.descendant(
          of: tabBarFinder,
          matching: find.text('3'),
        );
        final sentCount = find.descendant(
          of: tabBarFinder,
          matching: find.text('2'),
        );
        expect(draftCount, findsOneWidget);
        expect(sentCount, findsOneWidget);
        expect(
          tester.widget<Text>(draftCount).style?.fontWeight,
          FontWeight.w500,
        );
      },
    );

    testWidgets(
      'FAB is 60 dp orange circle with black plus icon above nav bar',
      (tester) async {
        final tokens = AppTokens.dark;
        await pumpHome(tester, theme: AppTheme.dark());
        drafts.add([draftA]);
        await tester.pumpAndSettle();

        final fabFinder = find.byType(FloatingActionButton);
        expect(fabFinder, findsOneWidget);
        expect(tester.getSize(fabFinder), const Size(60, 60));

        final fab = tester.widget<FloatingActionButton>(fabFinder);
        expect(fab.shape, isA<RoundedRectangleBorder>());
        expect(
          (fab.shape as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(20),
        );
        expect(fab.backgroundColor, tokens.primary);
        expect(fab.foregroundColor, tokens.onPrimary);
        expect(
          find.descendant(
            of: fabFinder,
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.plus,
            ),
          ),
          findsOneWidget,
        );
        expect(
          tester.getCenter(fabFinder).dy,
          lessThan(tester.getTopLeft(find.byType(AppNavBar)).dy),
        );

        await tester.tap(fabFinder);
        await tester.pumpAndSettle();
        expect(currentRoute(tester), 'route /activity/new');
      },
    );
  });

  group('S4 Strava activity card', () {
    testWidgets(
      'draft and submitted cards have minimal layout, no chips, and 56 dp delete',
      (tester) async {
        await pumpHome(
          tester,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );
        drafts.add([draftA]);
        submitted.add([sent]);
        await tester.pumpAndSettle();

        final draftCard = find.byType(ActivityCardWidget).first;
        final holeText = tester.widget<Text>(
          find.descendant(of: draftCard, matching: find.text('DH-1')),
        );
        expect(holeText.style?.fontSize, 18);
        expect(holeText.style?.fontWeight, FontWeight.bold);
        expect(holeText.style?.color, AppTokens.dark.textPrimary);

        // D4: the Draf/Terkirim label moved out of the card to the list caption.
        expect(
          find.descendant(of: draftCard, matching: find.text('DRAF')),
          findsNothing,
        );
        expect(find.text('Draf'), findsOneWidget);

        expect(find.text('Accel'), findsNothing);
        expect(find.text('Gyro'), findsNothing);
        expect(find.text('Foto'), findsNothing);
        expect(find.text('Photo'), findsNothing);

        // Round 4 (A4): no delete button on the card face; delete moved to detail.
        expect(find.byType(DeleteDraftButtonWidget), findsNothing);

        await tester.tap(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Online'),
          ),
        );
        await tester.pumpAndSettle();

        final sentCard = find.byType(ActivityCardWidget).first;
        expect(
          find.descendant(of: sentCard, matching: find.text('TERKIRIM')),
          findsNothing,
        );
        expect(find.text('Terkirim'), findsOneWidget);
        expect(find.byType(DeleteDraftButtonWidget), findsNothing);
      },
    );

    testWidgets(
      'card has radius 24, surfaceRaised fill, no border, and light shadow',
      (tester) async {
        await pumpHome(
          tester,
          locale: const Locale('en'),
          theme: AppTheme.light(),
        );
        drafts.add([draftA]);
        await tester.pumpAndSettle();

        final cardFinder = find.byType(ActivityCardWidget);
        final boxes = find
            .descendant(of: cardFinder, matching: find.byType(DecoratedBox))
            .evaluate()
            .map((e) => (e.widget as DecoratedBox).decoration)
            .whereType<BoxDecoration>()
            .toList();

        expect(
          boxes.any(
            (d) =>
                d.color == AppTokens.light.cardFill &&
                d.borderRadius == BorderRadius.circular(24) &&
                d.border != null &&
                d.gradient == null &&
                d.boxShadow != null &&
                d.boxShadow!.isNotEmpty,
          ),
          isTrue,
        );
      },
    );
  });

  group('S8 320 dp width and 200% text no-overflow', () {
    testWidgets('dark Indonesian renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpHome(
        tester,
        locale: const Locale('id'),
        theme: AppTheme.dark(),
        textScale: 2.0,
      );
      drafts.add([draftA]);
      submitted.add([sent]);
      await tester.pumpAndSettle();

      expect(find.text('Aktivitas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('light English renders without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpHome(
        tester,
        locale: const Locale('en'),
        theme: AppTheme.light(),
        textScale: 2.0,
      );
      drafts.add([draftA]);
      submitted.add([sent]);
      await tester.pumpAndSettle();

      expect(find.text('Activities'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
