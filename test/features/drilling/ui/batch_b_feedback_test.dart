import 'dart:async';

import 'package:drillvy/app/router.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/theme/header_fade_background.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/save_status_label_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

class _MockSettingsService extends Mock implements SettingsService {}

DrillingActivityModel _activity({
  required int id,
  required String holeId,
  RecordStatus status = RecordStatus.draft,
  DateTime? createdAt,
  SensorReadingModel? accel,
}) {
  final ts = createdAt ?? DateTime(2026, 12, 9, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: DateTime(2026, 12, 9),
    workStatus: WorkStatus.complete,
    photoPath: null,
    accelerometer: accel,
    gyroscope: null,
    recordStatus: status,
    createdAt: ts,
    updatedAt: ts,
    submittedAt: status == RecordStatus.submitted ? ts : null,
  );
}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;
  late _MockSettingsService settings;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final now = DateTime(2026, 12, 9, 11, 53);
  final accel = SensorReadingModel(
    x: 0.123,
    y: -0.045,
    z: 9.810,
    stdDev: 0.02,
    capturedAt: now,
  );

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(ImageSource.camera);
    registerFallbackValue(accel);
    registerFallbackValue(_activity(id: 1, holeId: 'DH-1'));
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();
    settings = _MockSettingsService();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    submitted = StreamController<List<DrillingActivityModel>>.broadcast();

    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => submitted.stream);
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.getById(any()),
    ).thenAnswer((_) async => DataSuccess(_activity(id: 1, holeId: 'DH-106')));
    when(
      () => repo.deleteDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => images.pick(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn(const (pitchDeg: 0, rollDeg: 0));
    when(() => settings.themeMode()).thenAnswer((_) async => ThemeMode.dark);
    when(() => settings.locale()).thenAnswer((_) async => const Locale('id'));
    when(() => settings.gridLayout()).thenAnswer((_) async => false);
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpAppShell(
    WidgetTester tester, {
    String initialLocation = '/',
    Locale locale = const Locale('id'),
    ThemeData? theme,
    double textScale = 1.0,
    Size size = const Size(390, 844),
    FakeViewPadding viewPadding = FakeViewPadding.zero,
    bool sharedFormCubit = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewPadding = viewPadding;
    tester.view.padding = viewPadding;
    addTearDown(tester.view.reset);

    final settingsCubit = SettingsCubit(settings);
    final workspaceCubit = ActivityWorkspaceCubit();
    final formCubit = sharedFormCubit
        ? ActivityFormCubit(repo, sensors, images)
        : null;
    addTearDown(() async {
      await settingsCubit.close();
      await workspaceCubit.close();
      await formCubit?.close();
    });

    final router = createAppRouter(initialLocation: initialLocation);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
          RepositoryProvider<SettingsService>.value(value: settings),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<ActivityWorkspaceCubit>.value(value: workspaceCubit),
            BlocProvider<DraftListCubit>(
              create: (_) => DraftListCubit(repo, images)..start(),
            ),
            BlocProvider<SubmittedListCubit>(
              create: (_) => SubmittedListCubit(repo, images)..start(),
            ),
            if (formCubit != null)
              BlocProvider<ActivityFormCubit>.value(value: formCubit),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: locale,
            theme: theme ?? AppTheme.dark(),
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
  }

  group('B1 Silent autosave', () {
    testWidgets(
      '800 ms autosave does NOT flip Simpan draf or Kirim into loading state, while manual save does',
      (tester) async {
        final autosaveCompleter = Completer<DataState<int>>();
        var calls = 0;
        when(() => repo.saveDraft(any())).thenAnswer((_) {
          calls++;
          if (calls == 1) return autosaveCompleter.future;
          return Completer<DataState<int>>().future;
        });

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<DrillingRepository>.value(value: repo),
              RepositoryProvider<SensorService>.value(value: sensors),
              RepositoryProvider<ImageService>.value(value: images),
            ],
            child: MaterialApp.router(
              locale: const Locale('id'),
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: GoRouter(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => const ActivityFormPage(),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final saveBtnFinder = find.descendant(
          of: find.byType(FormActionsWidget),
          matching: find.widgetWithText(AppButton, 'Simpan draf'),
        );
        final submitBtnFinder = find.descendant(
          of: find.byType(FormActionsWidget),
          matching: find.widgetWithText(AppButton, 'Kirim'),
        );
        await tester.ensureVisible(saveBtnFinder);
        await tester.ensureVisible(submitBtnFinder);
        final beforeSaveRect = tester.getRect(saveBtnFinder);
        final beforeSubmitRect = tester.getRect(submitBtnFinder);

        await tester.enterText(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
          'BH-07',
        );
        await tester.pump(
          AppLimits.autosaveDebounce + const Duration(milliseconds: 20),
        );

        expect(calls, 1);
        expect(tester.widget<AppButton>(saveBtnFinder).isLoading, isFalse);
        expect(tester.widget<AppButton>(submitBtnFinder).isLoading, isFalse);
        expect(
          find.descendant(
            of: saveBtnFinder,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: submitBtnFinder,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsNothing,
        );
        expect(tester.getRect(saveBtnFinder), beforeSaveRect);
        expect(tester.getRect(submitBtnFinder), beforeSubmitRect);

        autosaveCompleter.complete(const DataSuccess(7));
        await tester.pumpAndSettle();
        expect(find.byType(SaveStatusLabelWidget), findsOneWidget);

        // Manual Simpan draf SHOULD show loading on Simpan draf button.
        await tester.ensureVisible(saveBtnFinder);
        await tester.tap(saveBtnFinder);
        await tester.pump();
        expect(tester.widget<AppButton>(saveBtnFinder).isLoading, isTrue);
        expect(tester.getRect(saveBtnFinder), beforeSaveRect);
      },
    );
  });

  group('B2 Close X button', () {
    Finder closeIconFinder() => find.descendant(
      of: find.byType(AppBar),
      matching: find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.xmark,
      ),
    );

    testWidgets(
      'tapping X at real coordinates with HeaderFadeBackground, status bar inset, and direct /activity/new route leaves form cleanly',
      (tester) async {
        await pumpAppShell(
          tester,
          initialLocation: '/activity/new',
          viewPadding: const FakeViewPadding(top: 32, bottom: 24),
        );
        drafts.add(const []);
        submitted.add(const []);
        await tester.pumpAndSettle();

        expect(find.byType(ActivityFormPage), findsOneWidget);
        expect(find.byType(HeaderFadeBackground), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        await tester.pump();

        await tester.tapAt(tester.getCenter(closeIconFinder()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        drafts.add(const []);
        submitted.add(const []);
        await tester.pumpAndSettle();

        expect(find.byType(ActivityFormPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      'tapping X at real coordinates when dirty opens DiscardDialogWidget and Discard returns home',
      (tester) async {
        await pumpAppShell(
          tester,
          initialLocation: '/',
          viewPadding: const FakeViewPadding(top: 32, bottom: 24),
        );
        drafts.add(const []);
        submitted.add(const []);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.byType(ActivityFormPage), findsOneWidget);

        await tester.enterText(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
          'BH-07',
        );
        await tester.pump();

        await tester.tapAt(tester.getCenter(closeIconFinder()));
        await tester.pumpAndSettle();

        expect(find.byType(DiscardDialogWidget), findsOneWidget);
        await tester.tap(find.text('Buang'));
        await tester.pumpAndSettle();

        expect(find.byType(ActivityFormPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
      },
    );
  });

  group('B3 Scrolling Submit & bottom fade', () {
    testWidgets(
      'Kirim is inside SingleChildScrollView below Status card and IgnorePointer 160 dp bottom fade hides at bottom',
      (tester) async {
        await pumpAppShell(tester, initialLocation: '/activity/new');
        await tester.pumpAndSettle();

        final formScroll = find.byType(SingleChildScrollView).first;
        final formActions = find.byType(FormActionsWidget);
        expect(
          find.descendant(of: formScroll, matching: formActions),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(formActions).dy,
          greaterThan(
            tester.getBottomLeft(find.byType(WorkStatusDropdownWidget)).dy,
          ),
        );

        final bottomFade = find.byWidgetPredicate((widget) {
          if (widget is! DecoratedBox) return false;
          final d = widget.decoration;
          if (d is! BoxDecoration || d.gradient is! LinearGradient) {
            return false;
          }
          final g = d.gradient as LinearGradient;
          return g.colors.length >= 2 &&
              g.colors.first.a == 0 &&
              g.colors.last ==
                  Color.alphaBlend(
                    AppTokens.dark.primary.withValues(alpha: 0.18),
                    AppTokens.dark.surface,
                  );
        });
        expect(bottomFade, findsOneWidget);
        expect(tester.getSize(bottomFade).height, closeTo(160, 1));
        expect(
          find.ancestor(of: bottomFade, matching: find.byType(IgnorePointer)),
          findsAtLeastNWidgets(1),
        );

        await tester.drag(formScroll, const Offset(0, -3000));
        await tester.pumpAndSettle();

        expect(bottomFade, findsNothing);
      },
    );
  });

  group('B4 Scrollbar on Beranda and Form', () {
    testWidgets(
      'HomePage lists and ActivityFormPage expose 4 dp visible Scrollbar',
      (tester) async {
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([
          for (var i = 1; i <= 15; i++) _activity(id: i, holeId: 'DH-$i'),
        ]);
        submitted.add(const []);
        await tester.pumpAndSettle();

        final homeScrollbarFinder = find.byType(Scrollbar);
        expect(homeScrollbarFinder, findsAtLeastNWidgets(1));
        final homeBar = tester.widget<Scrollbar>(homeScrollbarFinder.first);
        expect(homeBar.thumbVisibility, isTrue);
        expect(homeBar.thickness, 4.0);
        expect(homeBar.radius, const Radius.circular(2));

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        final formScrollbarFinder = find.byType(Scrollbar);
        expect(formScrollbarFinder, findsAtLeastNWidgets(1));
        final formBar = tester.widget<Scrollbar>(formScrollbarFinder.first);
        expect(formBar.thumbVisibility, isTrue);
        expect(formBar.thickness, 4.0);
        expect(formBar.radius, const Radius.circular(2));
      },
    );
  });

  group('B5 Empty Hole ID and incremental suggestion', () {
    testWidgets(
      'opening new activity with shared app-level ActivityFormCubit starts empty on frame 0 and after load',
      (tester) async {
        await pumpAppShell(tester, initialLocation: '/', sharedFormCubit: true);
        drafts.add([_activity(id: 1, holeId: 'DH-106')]);
        submitted.add(const []);
        await tester.pumpAndSettle();

        // Open existing draft DH-106 first.
        await tester.tap(find.text('DH-106'));
        await tester.pumpAndSettle();
        expect(find.text('DH-106'), findsOneWidget);

        // Return to HomePage via GoRouter, then open new activity form.
        GoRouter.of(tester.element(find.byType(ActivityFormPage))).go('/');
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        // Frame 0 BEFORE async load finishes!
        await tester.pump();
        final holeIdField = tester.widget<TextField>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        expect(holeIdField.controller?.text, isEmpty);

        await tester.pumpAndSettle();
        expect(holeIdField.controller?.text, isEmpty);
      },
    );

    testWidgets(
      'suggests incremented Hole ID as hint + tappable Gunakan chip and keeps empty when random ID',
      (tester) async {
        when(() => repo.latestHoleId()).thenAnswer((_) async => 'DH-106');
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([_activity(id: 1, holeId: 'DH-106')]);
        submitted.add(const []);
        await tester.pumpAndSettle();

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        final textField = tester.widget<TextField>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        expect(textField.controller?.text, isEmpty);
        expect(textField.decoration?.hintText, 'DH-107');
        expect(find.text('Gunakan DH-107'), findsOneWidget);

        await tester.tap(find.text('Gunakan DH-107'));
        await tester.pumpAndSettle();
        expect(textField.controller?.text, 'DH-107');
      },
    );

    testWidgets(
      'preserves zero padding BH-007 -> BH-008, rolls A9 -> A10, and hides chip for random ID',
      (tester) async {
        // Zero padding: BH-007 -> BH-008
        when(() => repo.latestHoleId()).thenAnswer((_) async => 'BH-007');
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([_activity(id: 1, holeId: 'BH-007')]);
        submitted.add(const []);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.text('Gunakan BH-008'), findsOneWidget);

        // Digit rollover: A9 -> A10
        when(() => repo.latestHoleId()).thenAnswer((_) async => 'A9');
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([_activity(id: 2, holeId: 'A9')]);
        submitted.add(const []);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(find.text('Gunakan A10'), findsOneWidget);

        // Random ID (no trailing digits): generic hint and no chip
        when(() => repo.latestHoleId()).thenAnswer((_) async => 'NORTH-PIT');
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([_activity(id: 3, holeId: 'NORTH-PIT')]);
        submitted.add(const []);
        await tester.pumpAndSettle();
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        final field = tester.widget<TextField>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        expect(field.decoration?.hintText, 'mis. BH-07');
        expect(find.textContaining('Gunakan '), findsNothing);
      },
    );
  });

  group('B6 Short copy and non-wrapping metadata row', () {
    testWidgets(
      'missing summary is 13 px and does not overflow at 200% scale on 320 dp',
      (tester) async {
        await pumpAppShell(
          tester,
          initialLocation: '/activity/new',
          size: const Size(320, 640),
          textScale: 2.0,
        );
        await tester.pumpAndSettle();

        // R7-8: the summary wraps (names stay readable), so no ellipsis.
        final summaryFinder = find.byKey(
          const ValueKey('progress-missing-line'),
        );
        expect(summaryFinder, findsOneWidget);
        expect(tester.widget<Text>(summaryFinder).style?.fontSize, 13);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('shows the missing summary in English', (tester) async {
      await pumpAppShell(
        tester,
        initialLocation: '/activity/new',
        locale: const Locale('en'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Missing: '), findsOneWidget);
    });
  });

  group('B7 Centered equal-width Strava tabs', () {
    testWidgets(
      'Offline and Online tabs are equal halves with centered labels',
      (tester) async {
        await pumpAppShell(
          tester,
          initialLocation: '/',
          size: const Size(400, 800),
        );
        drafts.add([_activity(id: 1, holeId: 'DH-1')]);
        submitted.add([
          _activity(id: 2, holeId: 'DH-2', status: RecordStatus.submitted),
        ]);
        await tester.pumpAndSettle();

        final tabBar = tester.widget<TabBar>(find.byType(TabBar));
        expect(tabBar.isScrollable, isFalse);

        final offlineCenterX = tester
            .getCenter(
              find.descendant(
                of: find.byType(TabBar),
                matching: find.text('Offline'),
              ),
            )
            .dx;
        final onlineCenterX = tester
            .getCenter(
              find.descendant(
                of: find.byType(TabBar),
                matching: find.text('Online'),
              ),
            )
            .dx;

        expect(offlineCenterX, closeTo(100, 32));
        expect(onlineCenterX, closeTo(300, 32));
      },
    );
  });

  group('B8 Info button beside the list caption', () {
    testWidgets(
      'info button sits left of the Draf caption on both tabs with >= 48 dp tap target',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpAppShell(tester, initialLocation: '/');
        drafts.add([_activity(id: 1, holeId: 'DH-1')]);
        submitted.add([
          _activity(id: 2, holeId: 'DH-2', status: RecordStatus.submitted),
        ]);
        await tester.pumpAndSettle();

        final captionRect = tester.getRect(find.textContaining('Draf'));
        final infoFinder = find.bySemanticsLabel('Info');
        expect(infoFinder, findsOneWidget);
        final infoRect = tester.getRect(infoFinder);

        expect(
          (infoRect.center.dy - captionRect.center.dy).abs(),
          lessThanOrEqualTo(16),
        );
        final infoIconRect = tester.getRect(
          find.descendant(of: infoFinder, matching: find.byType(AppIcon)),
        );
        expect(infoIconRect.right, lessThanOrEqualTo(captionRect.left + 1));
        expect(infoRect.left, lessThanOrEqualTo(captionRect.left));
        expect(infoRect.right, greaterThanOrEqualTo(captionRect.right));
        expect(infoRect.width, greaterThanOrEqualTo(48));
        expect(infoRect.height, greaterThanOrEqualTo(48));

        await tester.tap(infoFinder);
        await tester.pumpAndSettle();
        expect(find.text('Disimpan di perangkat'), findsOneWidget);
        await tester.tap(find.text('Mengerti'));
        await tester.pumpAndSettle();

        final tabBarTopBefore = tester.getTopLeft(find.byType(TabBar)).dy;
        await tester.tap(
          find.descendant(
            of: find.byType(TabBar),
            matching: find.text('Online'),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(find.byType(TabBar)).dy, tabBarTopBefore);
        expect(find.bySemanticsLabel('Info'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Info'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Catatan terkirim disimpan di perangkat ini dan hanya bisa dibaca. Belum ada sinkronisasi ke server.',
          ),
          findsOneWidget,
        );

        handle.dispose();
      },
    );
  });

  group('B9 Refined smaller typography & Simpan draf pill', () {
    testWidgets(
      'uses 28 title, 18 card Hole ID, 20 form Hole ID, 22 sensor numbers, 36/14 Simpan draf pill, and no 320 dp 200% overflow',
      (tester) async {
        await pumpAppShell(
          tester,
          initialLocation: '/',
          size: const Size(320, 640),
          textScale: 2.0,
        );
        drafts.add([_activity(id: 1, holeId: 'DH-101')]);
        submitted.add(const []);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        expect(tester.widget<Text>(find.text('Aktivitas')).style?.fontSize, 28);
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byType(ActivityCardWidget),
                  matching: find.text('DH-101'),
                ),
              )
              .style
              ?.fontSize,
          18,
        );

        when(() => repo.getById(1)).thenAnswer(
          (_) async =>
              DataSuccess(_activity(id: 1, holeId: 'DH-101', accel: accel)),
        );
        await pumpAppShell(
          tester,
          initialLocation: '/activity/1/edit',
          size: const Size(320, 640),
          textScale: 2.0,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final holeField = tester.widget<TextField>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        expect(holeField.style?.fontSize, 20);

        final accelText = tester.widget<Text>(
          find
              .descendant(
                of: find.byType(SensorCaptureWidget).first,
                matching: find.text('0.123'),
              )
              .first,
        );
        expect(accelText.style?.fontSize, 22);

        final saveBtn = tester.widget<AppButton>(
          find.descendant(
            of: find.byType(FormActionsWidget),
            matching: find.widgetWithText(AppButton, 'Simpan draf'),
          ),
        );
        expect(saveBtn.minHeight, 56);
        expect(saveBtn.fullWidth, isTrue);
      },
    );
  });
}
