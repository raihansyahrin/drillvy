import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/offline_notice_widget.dart';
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
    ThemeData? theme,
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
          child: MaterialApp.router(
            routerConfig: router,
            locale: locale,
            theme: theme ?? AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('N1 Offline info button and bottom sheet', () {
    testWidgets(
      'renders ghost info button left of the list caption in >= 56 dp tap target',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpHome(
          tester,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );
        drafts.add([_activity(1, RecordStatus.draft)]);
        submitted.add([_activity(2, RecordStatus.submitted)]);
        await tester.pumpAndSettle();

        final notice = find.byType(OfflineNoticeWidget);
        expect(notice, findsOneWidget);
        expect(
          tester.getTopLeft(notice).dy,
          greaterThan(tester.getTopLeft(find.byType(TabBar)).dy),
        );

        // No inline strip copy in the list.
        expect(
          find.text('Draf tersimpan lokal di perangkat ini.'),
          findsNothing,
        );

        final infoIcon = find.descendant(
          of: notice,
          matching: find.byWidgetPredicate(
            (w) =>
                w is AppIcon &&
                w.icon == AppIcons.infoCircle &&
                w.color == AppTokens.dark.offlineChipFg,
          ),
        );
        expect(infoIcon, findsOneWidget);
        expect(
          tester.getCenter(infoIcon).dx,
          lessThan(tester.getTopLeft(find.textContaining('Draf')).dx),
        );

        // >= 56 dp tap area around the 40 dp filled box (round 5 item 7).
        final tapTarget = find.descendant(
          of: notice,
          matching: find.bySemanticsLabel('Info'),
        );
        expect(tapTarget, findsOneWidget);
        final tapSize = tester.getSize(tapTarget);
        expect(tapSize.width, greaterThanOrEqualTo(56));
        expect(tapSize.height, greaterThanOrEqualTo(56));

        final circleFinder = find.descendant(
          of: notice,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).color ==
                    AppTokens.dark.offlineChipBg,
          ),
        );
        expect(circleFinder, findsOneWidget);

        // Shown on Online tab too (owner: both tabs), with the read-only copy.
        await tester.tap(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Online'),
          ),
        );
        await tester.pumpAndSettle();
        expect(notice, findsOneWidget);

        handle.dispose();
      },
    );

    testWidgets(
      'tapping info button opens sheet with Disimpan di perangkat copy and Mengerti button',
      (tester) async {
        await pumpHome(
          tester,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );
        drafts.add([_activity(1, RecordStatus.draft)]);
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(OfflineNoticeWidget),
            matching: find.bySemanticsLabel('Info'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text('Disimpan di perangkat'), findsOneWidget);
        expect(
          find.text(
            'Draf disimpan di perangkat ini dan masih bisa diubah. '
            'Catatan terkirim juga disimpan di perangkat dan hanya bisa dibaca. '
            'Belum ada sinkronisasi ke server.',
          ),
          findsOneWidget,
        );
        expect(find.text('Mengerti'), findsOneWidget);

        await tester.tap(find.text('Mengerti'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
      },
    );
  });
}
