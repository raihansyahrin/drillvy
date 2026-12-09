import 'dart:async';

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
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _activity(int id, RecordStatus status) {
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
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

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
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Locale locale = const Locale('id'),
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
              locale: locale,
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

  group('N9 Shimmer loading', () {
    testWidgets(
      'shows 4 skeleton cards, hides 0 tab count, exposes Memuat semantics, then shows real cards',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHome(tester, locale: const Locale('id'));

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(ActivityCardWidget), findsNothing);
        expect(
          find.descendant(of: find.byType(TabBar), matching: find.text('0')),
          findsNothing,
        );
        expect(find.bySemanticsLabel('Memuat'), findsWidgets);

        // 4 skeleton cards (each uses CustomPaint or RepaintBoundary in list).
        expect(
          find.descendant(
            of: find.byType(TabBarView),
            matching: find.byType(CustomPaint),
          ),
          findsAtLeastNWidgets(4),
        );

        drafts.add([_activity(1, RecordStatus.draft)]);
        submitted.add([_activity(2, RecordStatus.submitted)]);
        await tester.pumpAndSettle();

        expect(find.byType(ActivityCardWidget), findsOneWidget);
        // R7-1: the count sits in the list caption, the tabs have none.
        expect(find.text('1 Draf'), findsOneWidget);
        expect(
          find.descendant(of: find.byType(TabBar), matching: find.text('1')),
          findsNothing,
        );

        handle.dispose();
      },
    );

    testWidgets(
      'is static when disableAnimations and disposes controller cleanly',
      (tester) async {
        await pumpHome(
          tester,
          locale: const Locale('en'),
          disableAnimations: true,
        );

        await tester.pumpAndSettle();
        expect(find.byType(ActivityCardWidget), findsNothing);

        // Unmount while still loading; must leave zero pending timers/tickers.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
