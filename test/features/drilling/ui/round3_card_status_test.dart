import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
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

// Round 3 D4 (owner change): list cards carry only the work status pill
// (Complete / Not Complete, tinted, with a plain dot); the Draft/Submitted
// meaning lives in a caption at the top of each list.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _activity(int id, RecordStatus status, WorkStatus work) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'u$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: work,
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

  final draftA = _activity(1, RecordStatus.draft, WorkStatus.complete);
  final draftB = _activity(2, RecordStatus.draft, WorkStatus.notComplete);
  final sent = _activity(3, RecordStatus.submitted, WorkStatus.complete);

  setUpAll(() => registerFallbackValue(draftA));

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
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpHome(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeData? theme,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomePage()),
        GoRoute(
          path: '/activity/:id',
          builder: (_, _) => const Scaffold(body: Text('route')),
        ),
        GoRoute(
          path: '/activity/new',
          builder: (_, _) => const Scaffold(body: Text('route')),
        ),
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Text('route')),
        ),
      ],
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
            theme: theme ?? AppTheme.light(),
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

  Future<void> openOnline(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(TabBar),
        matching: find.text(l10n(tester).tabOnline),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder cardOf(String holeId) => find.ancestor(
    of: find.text(holeId),
    matching: find.byType(ActivityCardWidget),
  );

  // The pill is the DecoratedBox (tinted, rounded) that wraps the status text.
  Finder pillOf(Finder card, String label) => find
      .ancestor(
        of: find.descendant(of: card, matching: find.text(label)),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color != null &&
              (w.decoration as BoxDecoration).borderRadius != null,
        ),
      )
      .first;

  bool sameRgb(Color a, Color b) =>
      (a.toARGB32() & 0x00FFFFFF) == (b.toARGB32() & 0x00FFFFFF);

  Future<void> showCards(WidgetTester tester) async {
    await pumpHome(tester);
    drafts.add([draftA, draftB]);
    submitted.add([sent]);
    await tester.pumpAndSettle();
  }

  group('card pill', () {
    testWidgets(
      'shows Complete / Not Complete text and no record-status label',
      (tester) async {
        await showCards(tester);
        final t = l10n(tester);
        for (final entry in {
          'DH-1': t.statusComplete,
          'DH-2': t.statusNotComplete,
        }.entries) {
          final card = cardOf(entry.key);
          expect(
            find.descendant(of: card, matching: find.text(entry.value)),
            findsOneWidget,
          );
          for (final gone in [t.badgeDraft, t.badgeSubmitted]) {
            expect(
              find.descendant(
                of: card,
                matching: find.textContaining(
                  RegExp(gone, caseSensitive: false),
                ),
              ),
              findsNothing,
            );
          }
        }
        await openOnline(tester);
        expect(
          find.descendant(
            of: cardOf('DH-3'),
            matching: find.text(t.statusComplete),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: cardOf('DH-3'),
            matching: find.textContaining(
              RegExp(t.badgeSubmitted, caseSensitive: false),
            ),
          ),
          findsNothing,
        );
      },
    );

    testWidgets('pill is tinted green (Complete) or amber (Not Complete)', (
      tester,
    ) async {
      await showCards(tester);
      final t = l10n(tester);
      final tokens = tester.element(find.byType(HomePage)).tokens;

      Color bg(Finder pill) =>
          ((tester.widget<DecoratedBox>(pill)).decoration as BoxDecoration)
              .color!;
      Color fg(Finder card, String label) => tester
          .widget<Text>(find.descendant(of: card, matching: find.text(label)))
          .style!
          .color!;

      final completeCard = cardOf('DH-1');
      final completePill = pillOf(completeCard, t.statusComplete);
      expect(sameRgb(bg(completePill), tokens.submittedAccent), isTrue);
      expect(bg(completePill).a, inInclusiveRange(0.05, 0.35));
      expect(
        sameRgb(fg(completeCard, t.statusComplete), tokens.submittedAccent),
        isTrue,
      );

      final notCard = cardOf('DH-2');
      final notPill = pillOf(notCard, t.statusNotComplete);
      expect(
        sameRgb(bg(notPill), tokens.draftAccent) ||
            sameRgb(bg(notPill), tokens.warning),
        isTrue,
      );
      expect(bg(notPill).a, inInclusiveRange(0.05, 0.35));
    });

    testWidgets(
      'pill is vertically centered on the card, draft and submitted',
      (tester) async {
        await showCards(tester);
        final t = l10n(tester);
        for (final entry in {
          'DH-1': t.statusComplete,
          'DH-2': t.statusNotComplete,
        }.entries) {
          final card = cardOf(entry.key);
          final pill = pillOf(card, entry.value);
          // Round 5b item 30: the pill is vertically centred on the card again.
          expect(
            tester.getCenter(pill).dy,
            closeTo(tester.getCenter(card).dy, 2),
            reason: entry.key,
          );
          // right side of the card
          expect(
            tester.getCenter(pill).dx,
            greaterThan(tester.getCenter(card).dx),
          );
        }
        await openOnline(tester);
        final card = cardOf('DH-3');
        expect(
          tester.getCenter(pillOf(card, t.statusComplete)).dy,
          closeTo(tester.getCenter(card).dy, 2),
        );
      },
    );

    testWidgets('pill holds a plain small dot, not an Icon widget', (
      tester,
    ) async {
      await showCards(tester);
      final t = l10n(tester);
      final pill = pillOf(cardOf('DH-1'), t.statusComplete);
      final dot = find.descendant(
        of: pill,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(dot, findsOneWidget);
      expect(tester.getSize(dot).width, inInclusiveRange(6, 8));
      expect(tester.getSize(dot).width, tester.getSize(dot).height);
      expect(
        find.descendant(of: pill, matching: find.byType(AppIcon)),
        findsNothing,
      );
      expect(
        find.descendant(of: pill, matching: find.byType(Icon)),
        findsNothing,
      );
    });

    testWidgets('only the chevron is an icon on a draft card', (tester) async {
      final handle = tester.ensureSemantics();
      await showCards(tester);
      final t = l10n(tester);

      final draftIcons = find.descendant(
        of: cardOf('DH-1'),
        matching: find.byType(AppIcon),
      );
      // Thumbnail placeholder icon + chevron. No delete icon on the card.
      expect(draftIcons, findsNWidgets(2));
      expect(
        find.descendant(
          of: cardOf('DH-1'),
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.navArrowRight,
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: cardOf('DH-1'),
          matching: find.bySemanticsLabel(t.deleteDraft),
        ),
        findsNothing,
      );

      await openOnline(tester);
      expect(
        find.descendant(of: cardOf('DH-3'), matching: find.byType(AppIcon)),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: cardOf('DH-3'), matching: find.byType(Icon)),
        findsNothing,
      );
      handle.dispose();
    });
  });

  group('list caption', () {
    testWidgets('Offline shows Drafts and Online shows Submitted, no count', (
      tester,
    ) async {
      await showCards(tester);
      expect(find.textContaining('Drafts'), findsOneWidget);
      await openOnline(tester);
      expect(find.textContaining('Submitted'), findsOneWidget);
      // captions sit under the tabs, above the first card
      final capTop = tester.getTopLeft(find.textContaining('Submitted')).dy;
      expect(
        capTop,
        greaterThan(tester.getBottomLeft(find.byType(TabBar)).dy - 1),
      );
      expect(capTop, lessThan(tester.getTopLeft(cardOf('DH-3')).dy));
    });

    testWidgets('Indonesian captions', (tester) async {
      await pumpHome(tester, locale: const Locale('id'));
      drafts.add([draftA, draftB]);
      submitted.add([sent]);
      await tester.pumpAndSettle();
      expect(find.textContaining('Draf'), findsOneWidget);
      await openOnline(tester);
      expect(find.textContaining('Terkirim'), findsOneWidget);
    });

    testWidgets('while loading it shows a skeleton, never a count of 0', (
      tester,
    ) async {
      await pumpHome(tester);
      expect(find.textContaining(RegExp(r'·\s*0\b')), findsNothing);
      drafts.add([]);
      await tester.pumpAndSettle();
      // loaded with zero items is allowed to show 0 or hide the caption,
      // but never both a skeleton and a count at once
      expect(tester.takeException(), isNull);
    });
  });
}
