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
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 7: home list header is symmetric.
// Law: info and filter buttons are the same size, equally far from the
// screen edges, vertically centred on one line; the caption centre is the
// screen centre at 360 dp width.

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

  testWidgets('info and filter buttons are symmetric at 360 dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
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
              routes: [
                GoRoute(path: '/', builder: (_, _) => const HomePage()),
                GoRoute(
                  path: '/activity/new',
                  builder: (_, _) => const Scaffold(body: Text('new')),
                ),
                GoRoute(
                  path: '/settings',
                  builder: (_, _) => const Scaffold(body: Text('settings')),
                ),
              ],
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
    drafts.add([draft]);
    submitted.add(const []);
    await tester.pumpAndSettle();

    final info = find.bySemanticsLabel('Info');
    final filter = find.bySemanticsLabel('Filter');
    expect(info, findsOneWidget);
    expect(filter, findsOneWidget);

    final infoRect = tester.getRect(info);
    final filterRect = tester.getRect(filter);

    // Item 29: equal hit-area height, equal outer distances, same vertical centre.
    expect(infoRect.height, filterRect.height);
    expect(infoRect.height, closeTo(48, 1));
    expect(infoRect.left, closeTo(360 - filterRect.right, 1));
    expect(infoRect.center.dy, closeTo(filterRect.center.dy, 1));

    // Visual pill (40 dp) and filter box (40 dp) have equal heights and equal
    // outer distances to the screen edges.
    final pillBox = find
        .descendant(
          of: info,
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration is BoxDecoration,
          ),
        )
        .first;
    final filterBox = find
        .descendant(
          of: filter,
          matching: find.byWidgetPredicate(
            (w) => w is Container && w.decoration is BoxDecoration,
          ),
        )
        .first;
    final pillBoxRect = tester.getRect(pillBox);
    final filterBoxRect = tester.getRect(filterBox);
    expect(pillBoxRect.height, closeTo(40, 1));
    expect(filterBoxRect.height, closeTo(40, 1));
    expect(pillBoxRect.left, closeTo(360 - filterBoxRect.right, 1));

    // Caption (Draf) is left-aligned inside the pill, not centred on screen.
    final caption = tester.getCenter(find.textContaining('Draf'));
    expect(caption.dx, lessThan(180));

    // Tapping the caption text opens the info sheet.
    await tester.tap(find.textContaining('Draf'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsOneWidget);
  });
}
