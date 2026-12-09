import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _activity({
  required int id,
  required RecordStatus status,
  WorkStatus workStatus = WorkStatus.complete,
}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: workStatus,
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
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final draftA = _activity(id: 1, status: RecordStatus.draft);
  final draftB = _activity(
    id: 2,
    status: RecordStatus.draft,
    workStatus: WorkStatus.notComplete,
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

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(HomePage)));

  Future<void> openOnlineTab(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(TabBar),
        matching: find.text(l10n(tester).tabOnline),
      ),
    );
    await tester.pumpAndSettle();
  }

  String currentRoute(WidgetTester tester) =>
      tester.widget<Text>(find.textContaining('route /')).data!;

  testWidgets('TabBar keeps 2 tabs styled without underline or divider', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftA]);
    await tester.pumpAndSettle();

    final tabBarFinder = find.byType(TabBar);
    expect(tabBarFinder, findsOneWidget);

    final tabBar = tester.widget<TabBar>(tabBarFinder);
    expect(tabBar.tabs.length, 2);
    expect(
      find.descendant(
        of: tabBarFinder,
        matching: find.text(l10n(tester).tabOffline),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: tabBarFinder,
        matching: find.text(l10n(tester).tabOnline),
      ),
      findsOneWidget,
    );
    expect(tabBar.indicator, isA<UnderlineTabIndicator>());
    expect(
      tabBar.dividerHeight == 0 || tabBar.dividerColor == Colors.transparent,
      isTrue,
    );
  });

  testWidgets(
    'app bar has no settings gear IconButton and settings label is in nav bar',
    (tester) async {
      final handle = tester.ensureSemantics();

      await pumpHome(tester);
      drafts.add([draftA]);
      await tester.pumpAndSettle();

      final appBar = find.byType(AppBar);
      expect(
        find.descendant(
          of: appBar,
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.settings,
          ),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: appBar, matching: find.byType(IconButton)),
        findsNothing,
      );

      expect(find.byKey(const Key('nav-home')), findsOneWidget);
      expect(find.byKey(const Key('nav-settings')), findsOneWidget);
      expect(find.bySemanticsLabel(l10n(tester).settings), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(currentRoute(tester), 'route /settings');
      handle.dispose();
    },
  );

  testWidgets('FAB is present and opens the new activity form', (tester) async {
    await pumpHome(tester);
    drafts.add([draftA]);
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(currentRoute(tester), 'route /activity/new');
  });

  testWidgets(
    'has no overflow at 320 dp width and 200% text scale in dark Indonesian',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpHome(
        tester,
        locale: const Locale('id'),
        theme: AppTheme.dark(),
        textScale: 2,
      );
      drafts.add([draftA, draftB]);
      submitted.add([sent]);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      await openOnlineTab(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
