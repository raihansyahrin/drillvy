import 'dart:async';
import 'dart:math' as math;

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

// Wide layouts (phone landscape, tablet): the list shows two cards per row,
// the nav bar is a centered pill, and the FAB never covers a card.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final now = DateTime(2026, 12, 8, 10, 30);

  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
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

  Future<void> pumpHome(
    WidgetTester tester, {
    required Size size,
    required int count,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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

  Rect cardRect(WidgetTester tester, int id) =>
      tester.getRect(find.byKey(ValueKey(id)).first);

  // The bar itself: the first Container under AppNavBar. The AppNavBar box
  // also holds the outer margin, so it is always full width.
  Rect navRect(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(AppNavBar),
          matching: find.byType(Container),
        )
        .first,
  );

  Rect fabRect(WidgetTester tester) =>
      tester.getRect(find.byType(FloatingActionButton));

  // Every card rect currently built on screen (the list is lazy).
  List<Rect> allCardRects(WidgetTester tester) => [
    for (final e in find.byType(ActivityCardWidget).evaluate())
      tester.getRect(find.byWidget(e.widget)),
  ];

  for (final size in const [Size(914, 411), Size(852, 393), Size(1194, 834)]) {
    testWidgets('wide ${size.width}x${size.height}: two cards per row', (
      tester,
    ) async {
      await pumpHome(tester, size: size, count: 6);
      expect(cardRect(tester, 1).top, cardRect(tester, 2).top);
      expect(cardRect(tester, 1).left, lessThan(cardRect(tester, 2).left));
      expect(cardRect(tester, 3).top, greaterThan(cardRect(tester, 1).top));
    });

    testWidgets('wide ${size.width}x${size.height}: nav is a centered pill', (
      tester,
    ) async {
      await pumpHome(tester, size: size, count: 6);
      final nav = navRect(tester);
      expect(nav.width, lessThanOrEqualTo(480));
      expect(nav.width, closeTo(math.min(480, size.width * 0.6), 0.5));
      expect(nav.center.dx, closeTo(size.width / 2, 0.5));
    });

    testWidgets('wide ${size.width}x${size.height}: last card clears nav, '
        'FAB overlaps no card', (tester) async {
      await pumpHome(tester, size: size, count: 30);
      final navTop = navRect(tester).top;
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();
      expect(cardRect(tester, 30).bottom, lessThanOrEqualTo(navTop));

      final fab = fabRect(tester);
      for (final card in allCardRects(tester)) {
        expect(card.overlaps(fab), isFalse, reason: 'card $card vs FAB $fab');
      }
    });
  }

  testWidgets('portrait 393x852: one card column, full-width nav bar', (
    tester,
  ) async {
    await pumpHome(tester, size: const Size(393, 852), count: 6);
    expect(cardRect(tester, 1).top, lessThan(cardRect(tester, 2).top));
    expect(navRect(tester).width, closeTo(393 - 32, 0.5));
  });
}
