import '../../../support/deps.dart';
import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_list_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/delete_draft_button_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/offline_notice_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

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
  late _MockSensorService sensors;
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
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(
      SensorReadingModel(
        x: 0,
        y: 0,
        z: 0,
        stdDev: 0,
        capturedAt: DateTime(2026),
      ),
    );
  });

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    sensors = _MockSensorService();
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
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(draftA));
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  GoRouter buildRouter({bool realDetail = false}) => GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomePage()),
      GoRoute(
        path: '/activity/new',
        builder: (_, _) => const Scaffold(body: Text('route /activity/new')),
      ),
      GoRoute(
        path: '/activity/:id',
        builder: (_, state) => realDetail
            ? ActivityFormPage(id: int.parse(state.pathParameters['id']!))
            : Scaffold(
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
    bool realDetail = false,
  }) async {
    await tester.pumpWidget(
      DepsScope(
        deps: [
          Dep<DrillingRepository>(repo),
          Dep<SensorService>(sensors),
          Dep<ImageService>(images),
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
            routerConfig: buildRouter(realDetail: realDetail),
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
      AppLocalizations.of(tester.element(find.byType(Navigator).first));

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

  testWidgets('shows two tabs labelled Offline and Online', (tester) async {
    await pumpHome(tester);

    final tabBar = find.byType(TabBar);
    expect(
      find.descendant(of: tabBar, matching: find.text('Offline')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: tabBar, matching: find.text('Online')),
      findsOneWidget,
    );
  });

  testWidgets('Offline tab lists drafts and Online tab lists submitted', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftA, draftB]);
    submitted.add([sent]);
    await tester.pumpAndSettle();

    expect(find.text('DH-1'), findsOneWidget);
    expect(find.text('DH-2'), findsOneWidget);
    expect(find.text('DH-3'), findsNothing);

    await openOnlineTab(tester);

    expect(find.text('DH-3'), findsOneWidget);
    expect(find.text('DH-1'), findsNothing);
    expect(find.text('DH-2'), findsNothing);
  });

  testWidgets('FAB opens the new activity form', (tester) async {
    await pumpHome(tester);
    drafts.add([draftA]);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(currentRoute(tester), 'route /activity/new');
  });

  testWidgets('tapping a draft card opens that activity', (tester) async {
    await pumpHome(tester);
    drafts.add([draftA, draftB]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('DH-2'));
    await tester.pumpAndSettle();

    expect(currentRoute(tester), 'route /activity/2');
  });

  testWidgets('tapping a submitted card opens that activity', (tester) async {
    await pumpHome(tester);
    drafts.add(const []);
    submitted.add([sent]);
    await tester.pumpAndSettle();
    await openOnlineTab(tester);

    await tester.tap(find.text('DH-3'));
    await tester.pumpAndSettle();

    expect(currentRoute(tester), 'route /activity/3');
  });

  testWidgets('draft cards have no delete button on the card face', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([draftA, draftB]);
    await tester.pumpAndSettle();

    expect(find.byType(DeleteDraftButtonWidget), findsNothing);
  });

  testWidgets('tapping delete shows an undo snackbar and undo restores', (
    tester,
  ) async {
    await pumpHome(tester, realDetail: true);
    drafts.add([draftA, draftB]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('DH-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n(tester).deleteAction));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is AppButton &&
              widget.variant == AppButtonVariant.destructive,
        ),
      ),
    );
    await tester.pump();
    drafts.add([draftB]);
    await tester.pump(const Duration(milliseconds: 300));

    verify(() => repo.deleteDraft(1)).called(1);
    expect(find.byKey(const Key('app_snackbar')), findsOneWidget);
    expect(find.text(l10n(tester).deleted), findsOneWidget);
    expect(find.text(l10n(tester).undo), findsOneWidget);

    await tester.tap(find.text(l10n(tester).undo));
    await tester.pump();

    verify(() => repo.restoreDraft(draftA)).called(1);
  });

  testWidgets('submitted cards have no delete button', (tester) async {
    await pumpHome(tester);
    drafts.add([draftA]);
    submitted.add([sent]);
    await tester.pumpAndSettle();
    await openOnlineTab(tester);

    expect(find.byType(ActivityCardWidget), findsOneWidget);
    expect(find.byType(DeleteDraftButtonWidget), findsNothing);
  });

  group('renders all five states', () {
    testWidgets('shows a progress indicator before and while loading', (
      tester,
    ) async {
      await pumpHome(tester);

      expect(
        find.descendant(
          of: find.byType(ActivityListWidget),
          matching: find.byType(AppSkeleton),
        ),
        findsWidgets,
      );
      expect(find.byType(ActivityCardWidget), findsNothing);
    });

    testWidgets('shows the list when loaded', (tester) async {
      await pumpHome(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      expect(find.byType(ActivityCardWidget), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(ActivityListWidget),
          matching: find.byType(AppSkeleton),
        ),
        findsNothing,
      );
    });

    testWidgets('shows the empty copy and the sample button when empty', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.add(const []);
      await tester.pumpAndSettle();

      final text = l10n(tester);
      expect(find.text(text.emptyOffline), findsOneWidget);
      expect(find.text(text.loadSamples), findsOneWidget);
    });

    testWidgets('shows the Online empty copy when nothing is submitted', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.add(const []);
      submitted.add(const []);
      await tester.pumpAndSettle();
      await openOnlineTab(tester);

      expect(find.text(l10n(tester).emptyOnline), findsOneWidget);
    });

    testWidgets('shows the error copy and a retry button on error', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.addError(Exception('stream broke'));
      await tester.pumpAndSettle();

      final text = l10n(tester);
      expect(find.text(text.errorGeneric), findsOneWidget);
      expect(find.text(text.retry), findsOneWidget);

      await tester.tap(find.text(text.retry));
      await tester.pump();

      verify(() => repo.watchByStatus(RecordStatus.draft)).called(2);
    });
  });

  group('offline notice', () {
    bool hasColor(Widget widget, Color color) => switch (widget) {
      DecoratedBox(:final decoration) =>
        decoration is BoxDecoration && decoration.color == color,
      Material(color: final materialColor) => materialColor == color,
      ColoredBox(color: final boxColor) => boxColor == color,
      Text(:final style) => style?.color == color,
      Icon(color: final iconColor) => iconColor == color,
      AppIcon(color: final iconColor) => iconColor == color,
      _ => false,
    };

    testWidgets('uses neutral tokens and not danger', (tester) async {
      await pumpHome(tester);
      drafts.add([draftA]);
      await tester.pumpAndSettle();
      final tokens = AppTokens.light;
      final notice = find.byType(OfflineNoticeWidget);

      expect(notice, findsOneWidget);
      expect(
        find.descendant(
          of: notice,
          matching: find.byWidgetPredicate(
            (w) => hasColor(w, tokens.offlineChipFg),
          ),
        ),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: notice,
          matching: find.byWidgetPredicate((w) => hasColor(w, tokens.danger)),
        ),
        findsNothing,
      );
    });

    testWidgets('sits left of the caption on both tabs', (tester) async {
      await pumpHome(tester);
      drafts.add([draftA]);
      submitted.add([sent]);
      await tester.pumpAndSettle();

      final captionLeft = tester
          .getTopLeft(find.textContaining(l10n(tester).listCaptionDraft))
          .dx;
      expect(
        tester.getTopLeft(find.byType(OfflineNoticeWidget)).dx,
        lessThan(captionLeft),
      );

      await openOnlineTab(tester);
      expect(find.byType(OfflineNoticeWidget), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(OfflineNoticeWidget)).dx,
        lessThan(
          tester
              .getTopLeft(
                find.textContaining(l10n(tester).listCaptionSubmitted),
              )
              .dx,
        ),
      );
    });
  });

  testWidgets('cards show the status with an icon and text', (tester) async {
    await pumpHome(tester);
    drafts.add([draftA, draftB]);
    submitted.add([sent]);
    await tester.pumpAndSettle();
    final text = l10n(tester);

    for (final entry in {
      'DH-1': text.statusComplete,
      'DH-2': text.statusNotComplete,
    }.entries) {
      final card = find.ancestor(
        of: find.text(entry.key),
        matching: find.byType(ActivityCardWidget),
      );
      expect(
        find.descendant(of: card, matching: find.text(entry.value)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text(text.badgeDraft)),
        findsNothing,
      );
      expect(
        find.descendant(of: card, matching: find.text(text.badgeSubmitted)),
        findsNothing,
      );
    }

    await openOnlineTab(tester);
    final card = find.ancestor(
      of: find.text('DH-3'),
      matching: find.byType(ActivityCardWidget),
    );
    expect(
      find.descendant(of: card, matching: find.text(text.statusComplete)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text(text.badgeSubmitted)),
      findsNothing,
    );
  });

  testWidgets('buttons and icons have accessible labels', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpHome(tester);
    drafts.add([draftA]);
    await tester.pumpAndSettle();
    final text = l10n(tester);

    expect(find.bySemanticsLabel(text.newActivity), findsWidgets);
    expect(find.bySemanticsLabel(text.settings), findsWidgets);
    expect(find.bySemanticsLabel(text.deleteDraft), findsNothing);
    expect(find.bySemanticsLabel(RegExp(text.tabOffline)), findsWidgets);
    expect(find.bySemanticsLabel(RegExp(text.tabOnline)), findsWidgets);
    handle.dispose();
  });

  testWidgets('deleting announces the result and undo to screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final announcements = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final map = message as Map<Object?, Object?>;
        if (map['type'] == 'announce') {
          announcements.add('${(map['data']! as Map)['message']}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          ),
    );
    await pumpHome(tester, realDetail: true);
    drafts.add([draftA, draftB]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('DH-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n(tester).deleteAction));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is AppButton &&
              widget.variant == AppButtonVariant.destructive,
        ),
      ),
    );
    await tester.pump();
    drafts.add([draftB]);
    await tester.pump(const Duration(milliseconds: 300));

    final text = l10n(tester);
    expect(announcements.any((a) => a.contains(text.deleted)), isTrue);
    expect(find.bySemanticsLabel(RegExp(text.undo)), findsWidgets);
    handle.dispose();
  });

  group('has no overflow at 320 dp width and 200% text in dark Indonesian', () {
    Future<void> pumpNarrow(WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpHome(
        tester,
        locale: const Locale('id'),
        theme: AppTheme.dark(),
        textScale: 2,
      );
    }

    testWidgets('on the Offline tab', (tester) async {
      await pumpNarrow(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('on the Online tab', (tester) async {
      await pumpNarrow(tester);
      drafts.add(const []);
      submitted.add([sent]);
      await tester.pumpAndSettle();
      await openOnlineTab(tester);

      expect(tester.takeException(), isNull);
    });

    testWidgets('on the empty and error states', (tester) async {
      await pumpNarrow(tester);
      drafts.add(const []);
      submitted.addError(Exception('stream broke'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await openOnlineTab(tester);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('scrolls through 10000 drafts without an exception', (
    tester,
  ) async {
    final many = [
      for (var i = 1; i <= 10000; i++)
        _activity(id: i, status: RecordStatus.draft),
    ];
    await pumpHome(tester);
    drafts.add(many);
    await tester.pumpAndSettle();

    final list = find.byType(Scrollable).last;
    for (var i = 0; i < 5; i++) {
      await tester.fling(list, const Offset(0, -3000), 8000);
      await tester.pump(const Duration(milliseconds: 100));
    }
    for (var i = 0; i < 20 && find.text('DH-10000').evaluate().isEmpty; i++) {
      final position = tester.state<ScrollableState>(list).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('DH-10000'), findsOneWidget);
  });

  group('search', () {
    testWidgets('icon opens a field, typing filters, X restores the list', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'dh-2');
      await tester.pumpAndSettle();
      expect(find.text('DH-2'), findsOneWidget);
      expect(find.text('DH-1'), findsNothing);

      await tester.tap(find.bySemanticsLabel('Close search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.text('DH-1'), findsOneWidget);
      expect(find.text('DH-2'), findsOneWidget);
    });

    testWidgets('matches the work status label and keeps the tab count', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      // draftA is Complete, draftB is Not Complete: "not" only fits draftB.
      await tester.enterText(find.byType(TextField), 'not');
      await tester.pumpAndSettle();
      expect(find.text('DH-2'), findsOneWidget);
      expect(find.text('DH-1'), findsNothing);
      expect(find.textContaining('2 '), findsWidgets);
    });

    testWidgets('no match shows No results without a reset button', (
      tester,
    ) async {
      await pumpHome(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOneWidget);
      expect(find.text('Reset filter'), findsNothing);
      // Same empty-state look as the other states: an icon above the text.
      expect(
        find.descendant(
          of: find.byType(CustomScrollView).first,
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.search,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the query follows the user to the Online tab', (tester) async {
      await pumpHome(tester);
      drafts.add([draftA]);
      submitted.add([sent]);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      await openOnlineTab(tester);
      expect(find.text('No results'), findsOneWidget);
      expect(find.text('DH-3'), findsNothing);
    });

    testWidgets('matches the date as the cards show it', (tester) async {
      await pumpHome(tester);
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '8 dec');
      await tester.pumpAndSettle();
      expect(find.text('DH-1'), findsOneWidget);
      expect(find.text('DH-2'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'nov');
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOneWidget);
    });

    testWidgets(
      'tapping outside the field closes the keyboard, not the search',
      (tester) async {
        await pumpHome(tester);
        drafts.add([draftA, draftB]);
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'dh');
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);

        await tester.tap(find.text('Activities'));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isFalse);
        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('DH-1'), findsOneWidget);
      },
    );

    testWidgets(
      'the Complete label also matches Not Complete, as a substring',
      (tester) async {
        await pumpHome(tester);
        drafts.add([draftA, draftB]);
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel('Search'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'complete');
        await tester.pumpAndSettle();
        expect(find.text('DH-1'), findsOneWidget);
        expect(find.text('DH-2'), findsOneWidget);
      },
    );

    testWidgets('works in Indonesian', (tester) async {
      await pumpHome(tester, locale: const Locale('id'));
      drafts.add([draftA, draftB]);
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('Cari'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'belum');
      await tester.pumpAndSettle();
      expect(find.text('DH-2'), findsOneWidget);
      expect(find.text('DH-1'), findsNothing);
    });
  });
}
