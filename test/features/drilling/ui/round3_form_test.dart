import 'dart:async';
import 'dart:io';

import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

// Round 3 tests: D1 (duplicate notice), D2 (app bar per mode),
// D3 (read-only detail), D5 (scroll-to-bottom button).

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final en = lookupAppLocalizations(const Locale('en'));
  final id = lookupAppLocalizations(const Locale('id'));
  final now = DateTime(2026, 12, 9, 10, 42);
  final today = DateUtils.dateOnly(now);

  final accel = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );
  final gyro = SensorReadingModel(
    x: 0.001,
    y: 0.002,
    z: 0.003,
    stdDev: 0.01,
    capturedAt: now,
  );

  DrillingActivityModel makeActivity({
    int actId = 7,
    String holeId = 'DH-001',
    RecordStatus recordStatus = RecordStatus.draft,
  }) => DrillingActivityModel(
    id: actId,
    uuid: 'uuid-$actId',
    holeId: holeId,
    activityDate: today,
    workStatus: WorkStatus.complete,
    photoPath: '/tmp/existing.jpg',
    accelerometer: accel,
    gyroscope: gyro,
    recordStatus: recordStatus,
    createdAt: now,
    updatedAt: now,
    submittedAt: recordStatus == RecordStatus.submitted ? now : null,
  );

  final twin = makeActivity(actId: 99);

  void stubDuplicate(DrillingActivityModel? result) {
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => result);
  }

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(today);
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(ImageSource.camera);
    registerFallbackValue(accel);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();
    stubDuplicate(null);
    when(
      () => repo.getById(7),
    ).thenAnswer((_) async => DataSuccess(makeActivity()));
    when(() => repo.getById(99)).thenAnswer((_) async => DataSuccess(twin));
    when(() => repo.latestHoleId()).thenAnswer((_) async => null);
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn((pitchDeg: 1.2, rollDeg: 3.4));
  });

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  Future<GoRouter> pumpForm(
    WidgetTester tester, {
    int? recordId,
    bool pushed = false,
    ThemeData? theme,
    Locale locale = const Locale('en'),
    double textScale = 1,
    bool disableAnimations = false,
    Size size = const Size(800, 3000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final target = recordId == null
        ? '/activity/new'
        : '/activity/$recordId/edit';
    final router = GoRouter(
      initialLocation: pushed ? '/' : target,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) => Scaffold(
            body: Text('home ${state.uri.queryParameters['tab'] ?? 'none'}'),
          ),
        ),
        GoRoute(
          path: '/activity/new',
          builder: (_, _) => const ActivityFormPage(),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (_, state) =>
              ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, state) =>
                  ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: theme ?? AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (pushed) {
      unawaited(router.push<void>(target));
      await tester.pumpAndSettle();
    }
    return router;
  }

  Finder inAppBar(Finder f) =>
      find.descendant(of: find.byType(AppBar), matching: f);

  Finder appIcon(AppIcons icon) =>
      find.byWidgetPredicate((w) => w is AppIcon && w.icon == icon);

  Future<void> chooseNotComplete(WidgetTester tester) async {
    await tester.tap(find.byType(WorkStatusDropdownWidget));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.statusNotComplete).last);
    await tester.pumpAndSettle();
  }

  group('D1 duplicate notice', () {
    testWidgets(
      'editing other fields of a draft that has a twin shows no notice',
      (tester) async {
        stubDuplicate(twin);
        await pumpForm(tester, recordId: 7);

        await chooseNotComplete(tester);
        await tester.pump(AppLimits.autosaveDebounce);
        await tester.pumpAndSettle();

        verify(() => repo.saveDraft(any())).called(greaterThanOrEqualTo(1));
        expect(find.byType(DuplicateNoticeWidget), findsNothing);
        expect(find.textContaining('already exists'), findsNothing);
      },
    );

    testWidgets('changing Hole ID to collide shows a compact inline warning', (
      tester,
    ) async {
      stubDuplicate(twin);
      await pumpForm(tester, recordId: 7);

      await tester.enterText(holeIdInput(), 'DH-002');
      await tester.pump(AppLimits.autosaveDebounce);
      await tester.pumpAndSettle();

      final notice = find.byType(DuplicateNoticeWidget);
      expect(notice, findsOneWidget);
      expect(find.textContaining('already exists'), findsOneWidget);
      expect(
        find.descendant(of: notice, matching: find.text(en.viewAction)),
        findsOneWidget,
      );
      // compact: one line, not a heavy card
      expect(tester.getSize(notice).height, lessThan(64));
      expect(
        tester.getTopLeft(notice).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byType(HoleIdFieldWidget)).dy - 0.5,
        ),
      );
    });

    testWidgets('View opens the twin', (tester) async {
      stubDuplicate(twin);
      final router = await pumpForm(tester, recordId: 7);

      await tester.enterText(holeIdInput(), 'DH-002');
      await tester.pump(AppLimits.autosaveDebounce);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DuplicateNoticeWidget),
          matching: find.text(en.viewAction),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        equals('/activity/99'),
      );
    });

    test(
      'changing the date to collide sets the notice, other edits do not',
      () {
        fakeAsync((async) {
          stubDuplicate(twin);
          final cubit = ActivityFormCubit(
            repo,
            sensors,
            images,
            clock: () => now,
          );
          unawaited(cubit.load(7));
          async.flushMicrotasks();

          cubit.setWorkStatus(WorkStatus.notComplete);
          async.elapse(AppLimits.autosaveDebounce);
          async.flushMicrotasks();
          expect(cubit.state.duplicateNotice, isNull);

          cubit.setDate(today.subtract(const Duration(days: 1)));
          async.elapse(AppLimits.autosaveDebounce);
          async.flushMicrotasks();
          expect(cubit.state.duplicateNotice, equals(twin));

          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      },
    );
  });

  group('D2 app bar per mode', () {
    testWidgets('new activity: title Aktivitas baru and Close X that pops', (
      tester,
    ) async {
      await pumpForm(tester, pushed: true);

      expect(inAppBar(find.text(en.newActivity)), findsOneWidget);
      expect(inAppBar(appIcon(AppIcons.xmark)), findsOneWidget);
      expect(inAppBar(appIcon(AppIcons.navArrowLeft)), findsNothing);

      await tester.tap(inAppBar(appIcon(AppIcons.xmark)));
      await tester.pumpAndSettle();
      expect(find.text('home none'), findsOneWidget);
    });

    testWidgets('existing draft: title Ubah draf and back chevron that pops', (
      tester,
    ) async {
      await pumpForm(tester, recordId: 7, pushed: true);

      expect(inAppBar(find.text(en.editDraftTitle)), findsOneWidget);
      expect(inAppBar(find.text(en.newActivity)), findsNothing);
      expect(inAppBar(appIcon(AppIcons.navArrowLeft)), findsOneWidget);
      expect(inAppBar(appIcon(AppIcons.xmark)), findsNothing);

      await tester.tap(inAppBar(appIcon(AppIcons.navArrowLeft)));
      await tester.pumpAndSettle();
      expect(find.text('home none'), findsOneWidget);
    });

    testWidgets('read-only detail: title Detail catatan and back chevron', (
      tester,
    ) async {
      when(() => repo.getById(7)).thenAnswer(
        (_) async =>
            DataSuccess(makeActivity(recordStatus: RecordStatus.submitted)),
      );
      await pumpForm(tester, recordId: 7, pushed: true);

      expect(inAppBar(find.text(en.recordDetailTitle)), findsOneWidget);
      expect(inAppBar(find.text(en.newActivity)), findsNothing);
      expect(inAppBar(appIcon(AppIcons.navArrowLeft)), findsOneWidget);
      expect(inAppBar(appIcon(AppIcons.xmark)), findsNothing);
      // no Save as Draft in the detail app bar
      expect(inAppBar(find.text(en.saveAsDraft)), findsNothing);

      await tester.tap(inAppBar(appIcon(AppIcons.navArrowLeft)));
      await tester.pumpAndSettle();
      expect(find.text('home none'), findsOneWidget);
    });

    testWidgets('titles use the Indonesian copy', (tester) async {
      await pumpForm(tester, recordId: 7, locale: const Locale('id'));
      expect(inAppBar(find.text(id.editDraftTitle)), findsOneWidget);
      expect(id.editDraftTitle, 'Ubah draf');
    });
  });

  group('D3 read-only detail', () {
    setUp(() {
      when(() => repo.getById(7)).thenAnswer(
        (_) async =>
            DataSuccess(makeActivity(recordStatus: RecordStatus.submitted)),
      );
    });

    testWidgets('no card in the body; info button in the app bar opens the '
        'submitted date sheet', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester, recordId: 7);

      expect(readOnlyText(), findsNothing);
      expect(find.text(en.readOnlySubmitted), findsNothing);
      expect(inAppBar(appIcon(AppIcons.infoCircle)), findsOneWidget);

      await tester.tap(inAppBar(appIcon(AppIcons.infoCircle)));
      await tester.pumpAndSettle();

      final sheet = find.byType(AppBottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(
          of: sheet,
          matching: find.text(en.submittedAtLine('Wed, 9 Dec 2026, 10:42')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.textContaining(AppDateFormat.date(now, 'en')),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('info sheet shows Submitted and the fixed time in en', (
      tester,
    ) async {
      await pumpForm(tester, recordId: 7);
      await tester.tap(inAppBar(appIcon(AppIcons.infoCircle)));
      await tester.pumpAndSettle();

      final sheet = find.byType(AppBottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text(en.badgeSubmitted)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Submitted Wed, 9 Dec 2026, 10:42'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text(en.readOnlySubmitted)),
        findsOneWidget,
      );
      expect(readOnlyText(), findsNothing);
    });

    testWidgets('info sheet shows Terkirim and the 24h time in id', (
      tester,
    ) async {
      await pumpForm(tester, recordId: 7, locale: const Locale('id'));
      await tester.tap(inAppBar(appIcon(AppIcons.infoCircle)));
      await tester.pumpAndSettle();

      final sheet = find.byType(AppBottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text(id.badgeSubmitted)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheet,
          matching: find.text('Terkirim Rab, 9 Des 2026, 10.42'),
        ),
        findsOneWidget,
      );
      expect(readOnlyText(), findsNothing);
    });

    testWidgets('lock is a decorative status mark: tap opens no sheet', (
      tester,
    ) async {
      await pumpForm(tester, recordId: 7);
      final lock = appIcon(AppIcons.lock);
      expect(lock, findsOneWidget);
      await tester.tap(lock);
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomSheet), findsNothing);
    });

    testWidgets('date shows the long one-line form on a 411 dp screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      // Real font metrics: the test default (Ahem) is too wide to fit.
      await tester.runAsync(() async {
        final loader = FontLoader('PlusJakartaSans');
        for (final file in [
          'assets/fonts/PlusJakartaSans-Regular.ttf',
          'assets/fonts/PlusJakartaSans-Medium.ttf',
        ]) {
          final bytes = await File(file).readAsBytes();
          loader.addFont(Future.value(ByteData.sublistView(bytes)));
        }
        await loader.load();
      });
      await pumpForm(tester, recordId: 7);

      expect(
        find.text(DateFormat('EEEE, d MMMM y', 'en').format(today)),
        findsOneWidget,
      );
    });

    testWidgets('fields are static rows with no input boxes or buttons', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester, recordId: 7);

      expect(find.byType(TextField), findsNothing);
      expect(find.byType(EditableText), findsNothing);
      expect(find.byType(WorkStatusDropdownWidget), findsNothing);
      expect(find.byType(DropdownButton<WorkStatus>), findsNothing);
      for (final label in [
        en.captureData,
        en.takePicture,
        en.saveAsDraft,
        en.submit,
      ]) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(OutlinedButton), findsNothing);
      expect(find.byType(AppButton), findsNothing);

      expect(find.text('DH-001'), findsOneWidget);
      expect(find.textContaining('9.800'), findsOneWidget);
      expect(
        find.textContaining(RegExp(en.fieldHoleId, caseSensitive: false)),
        findsWidgets,
      );
      // work status shown like the list pill (Complete / Not Complete)
      expect(find.text(en.statusComplete), findsOneWidget);
      handle.dispose();
    });

    testWidgets('no overflow at 320 dp and 200% text', (tester) async {
      await pumpForm(
        tester,
        recordId: 7,
        theme: AppTheme.dark(),
        locale: const Locale('id'),
        textScale: 2,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -4000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('D5 scroll-to-bottom button', () {
    Finder button() => find.bySemanticsLabel(en.scrollToBottom);
    Finder arrow() => appIcon(AppIcons.arrowDown);

    ScrollPosition position(WidgetTester tester) => tester
        .state<ScrollableState>(
          find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axis == Axis.vertical,
              )
              .first,
        )
        .position;

    const small = Size(390, 520);

    testWidgets('visible when scrollable and not at the end, styled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester, size: small);

      expect(position(tester).maxScrollExtent, greaterThan(0));
      expect(arrow(), findsOneWidget);
      expect(button(), findsOneWidget);
      final rect = tester.getSemantics(button()).rect;
      expect(rect.width, greaterThanOrEqualTo(56));
      expect(rect.height, greaterThanOrEqualTo(56));
      // bottom-center
      final c = tester.getCenter(arrow());
      expect(c.dx, closeTo(small.width / 2, 1));
      expect(c.dy, greaterThan(small.height * 0.6));
      // round 56 dp circle (B12: was 44)
      final circle = find
          .ancestor(
            of: arrow(),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          )
          .first;
      expect(tester.getSize(circle), const Size(56, 56));
      handle.dispose();
    });

    testWidgets('tap animates to the end then the button hides', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester, size: small);

      await tester.tap(arrow());
      await tester.pump(); // ticker starts on its first frame
      await tester.pump(const Duration(milliseconds: 100));
      final mid = position(tester).pixels;
      expect(mid, greaterThan(0));
      expect(mid, lessThan(position(tester).maxScrollExtent));

      await tester.pumpAndSettle();
      expect(position(tester).pixels, position(tester).maxScrollExtent);
      expect(arrow(), findsNothing);
      expect(button(), findsNothing);
      handle.dispose();
    });

    testWidgets('tap jumps instantly when animations are disabled', (
      tester,
    ) async {
      await pumpForm(tester, size: small, disableAnimations: true);

      await tester.tap(arrow());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(position(tester).pixels, position(tester).maxScrollExtent);
    });

    testWidgets('hidden when the form is already at the end by dragging', (
      tester,
    ) async {
      await pumpForm(tester, size: small);

      await tester.drag(
        find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axis == Axis.vertical,
            )
            .first,
        const Offset(0, -4000),
      );
      await tester.pumpAndSettle();
      expect(arrow(), findsNothing);
    });

    testWidgets('not shown when the content fits the screen', (tester) async {
      await pumpForm(tester, size: const Size(800, 3000));
      expect(arrow(), findsNothing);
    });

    testWidgets('320 dp, 200% text, Indonesian dark: no overflow', (
      tester,
    ) async {
      await pumpForm(
        tester,
        theme: AppTheme.dark(),
        locale: const Locale('id'),
        textScale: 2,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      expect(arrow(), findsOneWidget);
      await tester.tap(arrow());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

/// Any visible text that still says read-only (en or id).
Finder readOnlyText() => find.byWidgetPredicate(
  (w) =>
      w is Text &&
      RegExp(
        r'read[- ]only|baca[- ]saja',
        caseSensitive: false,
      ).hasMatch(w.data ?? ''),
);
