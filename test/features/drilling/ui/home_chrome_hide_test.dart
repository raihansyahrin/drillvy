import '../../../support/deps.dart';
import 'dart:async';

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

// R7-19: on a list longer than the screen, scrolling down slides the title
// row and the nav bar away, scrolling up brings them back. A short list
// never hides them.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final now = DateTime(2026, 12, 8, 10, 30);
  final draft = DrillingActivityModel(
    id: 1,
    uuid: 'uuid-1',
    holeId: 'DH-107',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );

  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
    registerFallbackValue(draft);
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
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpHome(WidgetTester tester, int count) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DepsScope(
        deps: [Dep<DrillingRepository>(repo), Dep<ImageService>(images)],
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
            routerConfig: GoRouter(
              routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
            ),
            locale: const Locale('id'),
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
    drafts.add([
      for (var i = 1; i <= count; i++)
        DrillingActivityModel(
          id: i,
          uuid: 'uuid-$i',
          holeId: 'DH-$i',
          activityDate: DateTime(2026, 12, 8),
          workStatus: WorkStatus.complete,
          photoPath: null,
          accelerometer: null,
          gyroscope: null,
          recordStatus: RecordStatus.draft,
          createdAt: now,
          updatedAt: now,
          submittedAt: null,
        ),
    ]);
    submitted.add(const []);
    await tester.pumpAndSettle();
  }

  double navTop(WidgetTester tester) =>
      tester.getRect(find.byType(AppNavBar)).top;
  double tabsTop(WidgetTester tester) =>
      tester.getRect(find.byType(TabBar)).top;

  testWidgets('long list: scroll down hides title and nav bar, up shows', (
    tester,
  ) async {
    await pumpHome(tester, 30);
    final navShown = navTop(tester);
    final tabsShown = tabsTop(tester);
    expect(navShown, lessThan(800));

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), greaterThanOrEqualTo(800));
    expect(tabsTop(tester), lessThan(tabsShown));

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), navShown);
    expect(tabsTop(tester), tabsShown);
  });

  testWidgets('search field stays on screen when the title row hides', (
    tester,
  ) async {
    await pumpHome(tester, 30);
    await tester.tap(find.bySemanticsLabel('Cari'));
    await tester.pumpAndSettle();
    final fieldShown = tester.getRect(find.byType(TextField));
    final tabsShown = tabsTop(tester);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    // The nav bar and the title slid away, so the chrome is hidden ...
    expect(navTop(tester), greaterThanOrEqualTo(800));
    expect(tabsTop(tester), lessThan(tabsShown));
    // ... but the search field is still fully visible below the status bar.
    final field = tester.getRect(find.byType(TextField));
    expect(field.top, greaterThanOrEqualTo(0));
    expect(field.bottom, lessThan(tabsTop(tester)));
    expect(field.height, fieldShown.height);
  });

  testWidgets('grid mode: long list hides title and nav bar, up shows', (
    tester,
  ) async {
    await pumpHome(tester, 30);
    await tester.tap(find.bySemanticsLabel('Tampilkan sebagai grid'));
    await tester.pumpAndSettle();
    final navShown = navTop(tester);
    final tabsShown = tabsTop(tester);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), greaterThanOrEqualTo(800));
    expect(tabsTop(tester), lessThan(tabsShown));

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), navShown);
    expect(tabsTop(tester), tabsShown);
  });

  testWidgets('jumping back to the top shows the title and nav bar', (
    tester,
  ) async {
    await pumpHome(tester, 30);
    final navShown = navTop(tester);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), greaterThanOrEqualTo(800));

    tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(CustomScrollView).first,
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position
        .jumpTo(0);
    await tester.pumpAndSettle();
    expect(navTop(tester), navShown);
  });

  testWidgets('short list never hides the title or the nav bar', (
    tester,
  ) async {
    await pumpHome(tester, 2);
    final navShown = navTop(tester);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(navTop(tester), navShown);
  });
}
