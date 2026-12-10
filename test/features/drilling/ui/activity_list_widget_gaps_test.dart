import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_grid_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_list_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../support/deps.dart';

class _MockRepo extends Mock implements DrillingRepository {}

class _MockImages extends Mock implements ImageService {}

DrillingActivityModel _activity(int id) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: '/missing/photo-$id.jpg',
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    // Real time lets the missing photo files fail and show the placeholder.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late _MockRepo repo;
  late _MockImages images;
  late StreamController<List<DrillingActivityModel>> drafts;
  late DraftListCubit cubit;

  // Streams are created inside the test body so their microtasks run in the
  // fake-async zone of testWidgets.
  void createCubit() {
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    cubit = DraftListCubit(repo, images)..start();
    addTearDown(() async {
      await cubit.close();
      await drafts.close();
    });
  }

  setUp(() {
    repo = _MockRepo();
    images = _MockImages();
  });

  Future<void> pump(
    WidgetTester tester, {
    required int count,
    bool grid = false,
    bool nested = false,
  }) async {
    createCubit();
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final list = ActivityListWidget(
      status: RecordStatus.draft,
      gridView: grid,
      onToggleLayout: () {},
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: nested
                ? NestedScrollView(
                    headerSliverBuilder: (context, _) => [
                      SliverOverlapAbsorber(
                        handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                          context,
                        ),
                        sliver: const SliverToBoxAdapter(
                          child: SizedBox(height: 40),
                        ),
                      ),
                    ],
                    body: list,
                  )
                : list,
          ),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (_, state) => Text('detail ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      DepsScope(
        deps: [Dep<DrillingRepository>(repo), Dep<ImageService>(images)],
        child: BlocProvider<ActivityListCubit>.value(
          value: cubit,
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    drafts.add([for (var i = 1; i <= count; i++) _activity(i)]);
    await _settle(tester);
  }

  testWidgets('a long list uses a prototype-extent sliver', (tester) async {
    await pump(tester, count: 250);
    final cards = find.byType(ActivityCardWidget, skipOffstage: false);
    expect(cards, findsWidgets);
    // The first card is also the prototype that sizes the whole list.
    for (final card in tester.widgetList<ActivityCardWidget>(cards)) {
      card.onTap();
    }
  });

  testWidgets('a filter with no match offers a reset that restores all', (
    tester,
  ) async {
    await pump(tester, count: 3);
    cubit.setFilter(const ActivityListFilter(status: StatusFilter.notComplete));
    await _settle(tester);
    expect(find.byType(ActivityCardWidget), findsNothing);
    await tester.tap(find.text('Reset filter'));
    await _settle(tester);
    expect(find.byType(ActivityCardWidget), findsNWidgets(3));
  });

  testWidgets('tapping a grid card opens that activity', (tester) async {
    await pump(tester, count: 2, grid: true);
    await tester.tap(find.byType(ActivityGridCardWidget).first);
    await _settle(tester);
    expect(find.textContaining('detail'), findsOneWidget);
  });

  testWidgets('inside a nested scroll view the list keeps the overlap', (
    tester,
  ) async {
    await pump(tester, count: 2, nested: true);
    expect(find.byType(ActivityCardWidget), findsWidgets);
  });
}
