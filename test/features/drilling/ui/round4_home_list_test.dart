import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_bottom_sheet.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 4 (owner feedback) for the list: A1 FAB, A2 caption + filter sheet,
// A3 date text, A20 info button placement.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _activity({
  required int id,
  required String holeId,
  required RecordStatus status,
  required DateTime date,
  WorkStatus workStatus = WorkStatus.complete,
}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: date,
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

  final today = DateUtils.dateOnly(DateTime.now());
  final oldDate = today.subtract(const Duration(days: 40));

  final draftNow = _activity(
    id: 1,
    holeId: 'DH-107',
    status: RecordStatus.draft,
    date: today,
  );
  final draftNotComplete = _activity(
    id: 2,
    holeId: 'DH-108',
    status: RecordStatus.draft,
    date: today,
    workStatus: WorkStatus.notComplete,
  );
  final draftOld = _activity(
    id: 3,
    holeId: 'DH-109',
    status: RecordStatus.draft,
    date: oldDate,
  );
  final sent = _activity(
    id: 4,
    holeId: 'DH-110',
    status: RecordStatus.submitted,
    date: DateTime(2026, 12, 8),
  );

  setUpAll(() async {
    await initializeDateFormatting('id');
    await initializeDateFormatting('en');
    registerFallbackValue(draftNow);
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
    Locale locale = const Locale('id'),
  }) async {
    tester.view.physicalSize = const Size(390, 844);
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
            routerConfig: buildRouter(),
            locale: locale,
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(HomePage)));

  Future<void> openFilterSheet(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Filter'));
    await tester.pumpAndSettle();
  }

  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byType(AppBottomSheet), matching: finder);

  testWidgets('FAB is a flat rounded rectangle 60 dp with no glow', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    final fab = find.byType(FloatingActionButton);
    expect(fab, findsOneWidget);

    final fabWidget = tester.widget<FloatingActionButton>(fab);
    expect(fabWidget.elevation ?? 0, 0);
    expect(fabWidget.shape, isA<RoundedRectangleBorder>());
    expect(
      (fabWidget.shape! as RoundedRectangleBorder).borderRadius,
      BorderRadius.circular(20),
    );
    expect(tester.getSize(fab), const Size(60, 60));

    // No orange glow: no DecoratedBox above the FAB may paint a boxShadow.
    final glowing = find
        .ancestor(of: fab, matching: find.byType(DecoratedBox))
        .evaluate()
        .map((e) => e.widget as DecoratedBox)
        .where(
          (box) =>
              box.decoration is BoxDecoration &&
              (box.decoration as BoxDecoration).boxShadow?.isNotEmpty == true,
        );
    expect(glowing, isEmpty);
  });

  testWidgets('caption is only Draf or Terkirim, with no count and no dot', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftNotComplete]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    expect(find.textContaining('Draf'), findsOneWidget);
    expect(find.textContaining('baca'), findsNothing);
    expect(find.textContaining('Draf ·'), findsNothing);
    expect(find.textContaining('Draf (2)'), findsNothing);

    await tester.tap(find.text(l10n(tester).tabOnline));
    await tester.pumpAndSettle();
    expect(find.textContaining('Terkirim'), findsOneWidget);
    expect(find.textContaining('Terkirim ·'), findsNothing);
    expect(find.textContaining('baca'), findsNothing);
  });

  testWidgets('filter button sits at the right of the caption row', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    final filter = find.bySemanticsLabel('Filter');
    expect(filter, findsOneWidget);
    // Owner decision: hit area 56 dp -> 48 dp, visible box stays 40 dp.
    expect(tester.getSize(filter).width, greaterThanOrEqualTo(48));
    expect(
      tester.getCenter(filter).dx,
      greaterThan(tester.getCenter(find.textContaining('Draf')).dx),
    );
  });

  testWidgets('filter sheet offers status and date choices and buttons', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftNotComplete, draftOld]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);

    expect(find.byType(AppBottomSheet), findsOneWidget);
    expect(inSheet(find.text('Filter & Urutkan')), findsOneWidget);
    expect(inSheet(find.text('Status')), findsOneWidget);
    expect(inSheet(find.text('Tanggal')), findsOneWidget);
    final text = l10n(tester);
    // "Semua" appears once per section (status and date), so it is two chips.
    expect(inSheet(find.text(text.filterAll)), findsNWidgets(2));
    // R7-2: the sort labels lost "dulu", so in Indonesian the two status
    // chips share their words with the two sort options.
    for (final chip in [text.statusComplete, text.statusNotComplete]) {
      expect(inSheet(find.text(chip)), findsWidgets, reason: chip);
    }
    for (final chip in [
      text.filterToday,
      text.filterLast7,
      text.filterLast30,
      text.filterPickDate,
    ]) {
      expect(inSheet(find.text(chip)), findsOneWidget, reason: chip);
    }
    expect(inSheet(find.text(l10n(tester).filterReset)), findsOneWidget);
    expect(inSheet(find.text(l10n(tester).filterApply)), findsOneWidget);
  });

  testWidgets('status filter narrows the Draf list in memory', (tester) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftNotComplete]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).statusNotComplete)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();

    expect(find.text('DH-107'), findsNothing);
    expect(find.text('DH-108'), findsOneWidget);
  });

  testWidgets('date filter 7 hari hides drafts older than a week', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftOld]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).filterLast7)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();

    expect(find.text('DH-107'), findsOneWidget);
    expect(find.text('DH-109'), findsNothing);
  });

  testWidgets('Reset restores every draft', (tester) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftNotComplete]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).statusNotComplete)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();
    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).filterReset)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();

    expect(find.text('DH-107'), findsOneWidget);
    expect(find.text('DH-108'), findsOneWidget);
  });

  testWidgets('empty filter result shows Tidak ada hasil and Reset filter', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).statusNotComplete)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada hasil'), findsOneWidget);
    expect(find.text('Reset filter'), findsOneWidget);
  });

  testWidgets('caption count keeps showing unfiltered totals', (tester) async {
    await pumpHome(tester);
    drafts.add([draftNow, draftNotComplete]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    await openFilterSheet(tester);
    await tester.tap(inSheet(find.text(l10n(tester).statusNotComplete)));
    await tester.tap(inSheet(find.text(l10n(tester).filterApply)));
    await tester.pumpAndSettle();

    // R7-1: the unfiltered total sits in the caption next to the info icon.
    expect(find.text('2 ${l10n(tester).listCaptionDraft}'), findsOneWidget);
  });

  testWidgets('info button sits left of the caption on Offline and Online', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    final info = find.bySemanticsLabel(l10n(tester).infoButtonLabel);
    expect(info, findsOneWidget);
    expect(
      tester.getCenter(info).dx,
      lessThan(tester.getCenter(find.textContaining('Draf')).dx),
    );

    await tester.tap(find.text(l10n(tester).tabOnline));
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.bySemanticsLabel(l10n(tester).infoButtonLabel)).dx,
      lessThan(tester.getCenter(find.textContaining('Terkirim')).dx),
    );
  });

  testWidgets('title row no longer has the info button on the app bar', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftNow]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    final appBarInfo = find.descendant(
      of: find.byType(AppBar),
      matching: find.bySemanticsLabel(l10n(tester).infoButtonLabel),
    );
    expect(appBarInfo, findsNothing);
  });

  testWidgets('card date reads weekday, day, short month and year in id', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([
      _activity(
        id: 5,
        holeId: 'DH-111',
        status: RecordStatus.draft,
        date: DateTime(2026, 12, 8),
      ),
    ]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    // 8 Des 2026 is a Tuesday.
    expect(find.text('Sel, 8 Des 2026'), findsOneWidget);
  });
}
