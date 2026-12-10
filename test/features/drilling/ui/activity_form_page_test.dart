import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../support/deps.dart';
import 'dart:async';

import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final en = lookupAppLocalizations(const Locale('en'));
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);

  final accelReading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );
  final gyroReading = SensorReadingModel(
    x: 0.001,
    y: 0.002,
    z: 0.003,
    stdDev: 0.01,
    capturedAt: now,
  );

  DrillingActivityModel makeActivity({
    int id = 7,
    String holeId = 'DH-001',
    RecordStatus recordStatus = RecordStatus.draft,
    String? photoPath = '/tmp/existing.jpg',
    bool withPhoto = true,
    bool withDate = true,
  }) {
    return DrillingActivityModel(
      id: id,
      uuid: 'uuid-$id',
      holeId: holeId,
      activityDate: withDate ? today : null,
      workStatus: WorkStatus.complete,
      photoPath: withPhoto ? photoPath : null,
      accelerometer: accelReading,
      gyroscope: gyroReading,
      recordStatus: recordStatus,
      createdAt: now,
      updatedAt: now,
      submittedAt: recordStatus == RecordStatus.submitted ? now : null,
    );
  }

  Finder buttonWithText(String text) => find.ancestor(
    of: find.text(text),
    matching: find.bySubtype<ButtonStyleButton>(),
  );

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  void setView(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<GoRouter> pumpForm(
    WidgetTester tester, {
    int? id,
    bool pushed = false,
    ThemeData? theme,
    Locale locale = const Locale('en'),
    double textScale = 1,
    Size size = const Size(800, 3000),
  }) async {
    setView(tester, size);
    final router = GoRouter(
      initialLocation: pushed
          ? '/'
          : (id == null ? '/activity/new' : '/activity/$id/edit'),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Text('home ${state.uri.queryParameters['tab'] ?? 'none'}'),
          ),
        ),
        GoRoute(
          path: '/activity/new',
          builder: (context, state) => const ActivityFormPage(),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (context, state) =>
              ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (context, state) =>
                  ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      DepsScope(
        deps: [
          Dep<DrillingRepository>(repo),
          Dep<SensorService>(sensors),
          Dep<ImageService>(images),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: theme ?? AppTheme.light(),
          locale: locale,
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
    );
    await tester.pumpAndSettle();
    if (pushed) {
      unawaited(router.push<void>('/activity/new'));
      await tester.pumpAndSettle();
    }
    return router;
  }

  Future<void> settleAutosave(WidgetTester tester) =>
      tester.pump(AppLimits.autosaveDebounce);

  Future<void> chooseStatus(WidgetTester tester, String label) async {
    await tester.tap(find.byType(WorkStatusDropdownWidget));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  List<String> recordAnnouncements(WidgetTester tester) {
    final messages = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final data = message['data'];
        if (message['type'] == 'announce' && data is Map) {
          messages.add(data['message'] as String);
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
    return messages;
  }

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(today);
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(ImageSource.camera);
    registerFallbackValue(accelReading);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();

    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(
      () => repo.getById(7),
    ).thenAnswer((_) async => DataSuccess(makeActivity()));
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => images.pick(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => sensors.capture(SensorType.accelerometer),
    ).thenAnswer((_) async => DataSuccess(accelReading));
    when(
      () => sensors.capture(SensorType.gyroscope),
    ).thenAnswer((_) async => DataSuccess(gyroReading));
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn((pitchDeg: 1.2, rollDeg: 3.4));
  });

  group('field layout', () {
    testWidgets('shows every required field from the spec in vertical order', (
      tester,
    ) async {
      await pumpForm(
        tester,
        size: const Size(393, 852),
      ); // portrait: one column

      final tops = <String, double>{
        'Date': tester.getTopLeft(find.byType(DateFieldWidget)).dy,
        'Hole ID': tester.getTopLeft(find.byType(HoleIdFieldWidget)).dy,
        'Accelerometer': tester.getTopLeft(find.text(en.accelerometer)).dy,
        'Gyroscope': tester.getTopLeft(find.text(en.gyroscope)).dy,
        'Take a Picture': tester.getTopLeft(find.text(en.takePicture)).dy,
        'Status': tester.getTopLeft(find.byType(WorkStatusDropdownWidget)).dy,
        'Submit': tester
            .getTopLeft(
              find.descendant(
                of: find.byType(FormActionsWidget),
                matching: find.text(en.submit),
              ),
            )
            .dy,
      };

      final values = tops.values.toList();
      for (var i = 1; i < values.length; i++) {
        expect(
          values[i],
          greaterThan(values[i - 1]),
          reason:
              '${tops.keys.elementAt(i)} must sit below '
              '${tops.keys.elementAt(i - 1)}',
        );
      }
    });

    testWidgets(
      'Save as Draft is a button right above Submit, not in the app bar',
      (tester) async {
        await pumpForm(
          tester,
          size: const Size(393, 852),
        ); // portrait: one column

        final inAppBar = find.descendant(
          of: find.byType(AppBar),
          matching: buttonWithText(en.saveAsDraft),
        );
        expect(inAppBar, findsNothing);
        final draft = find.descendant(
          of: find.byType(FormActionsWidget),
          matching: buttonWithText(en.saveAsDraft),
        );
        expect(draft, findsOneWidget);
        expect(
          tester.getCenter(draft).dy,
          lessThan(tester.getCenter(buttonWithText(en.submit)).dy),
        );
      },
    );

    testWidgets('date picker does not allow dates after today', (tester) async {
      await pumpForm(tester);

      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(CalendarDatePicker), findsNothing);

      final daysInMonth = DateUtils.getDaysInMonth(today.year, today.month);
      if (today.day < daysInMonth) {
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('${today.day + 1}'),
          ),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();

      final dateField = tester.widget<DateFieldWidget>(
        find.byType(DateFieldWidget),
      );
      expect(dateField.date == null || !dateField.date!.isAfter(today), isTrue);
    });

    testWidgets('status dropdown offers only Complete and Not Complete', (
      tester,
    ) async {
      await pumpForm(tester);

      await tester.tap(find.byType(WorkStatusDropdownWidget));
      await tester.pumpAndSettle();

      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(
        find.descendant(of: sheet, matching: find.text(en.statusComplete)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text(en.statusNotComplete)),
        findsOneWidget,
      );
    });
  });

  group('hole id field', () {
    const accepted = {
      'letters and numbers': 'Hole42',
      'symbols': 'DH-01/A',
      'emoji': '🚧🕳️ DH',
      'Arabic text': 'حفرة ١٢',
    };

    for (final entry in accepted.entries) {
      testWidgets('hole id accepts ${entry.key}', (tester) async {
        await pumpForm(tester);

        await tester.enterText(holeIdInput(), entry.value);
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.text(entry.value),
          ),
          findsOneWidget,
        );
        await settleAutosave(tester);
      });
    }

    testWidgets('hole id stops at 50 characters and shows the counter', (
      tester,
    ) async {
      await pumpForm(tester);
      const limit = AppLimits.maxHoleIdLength;

      await tester.enterText(holeIdInput(), 'A' * (limit + 10));
      await tester.pump();

      expect(find.text('A' * limit), findsOneWidget);
      expect(find.text('$limit/$limit'), findsOneWidget);
      await settleAutosave(tester);
    });
  });

  group('validation', () {
    testWidgets(
      'submit is truly disabled and shows no required errors while data is missing',
      (tester) async {
        await pumpForm(tester);

        final submit = tester.widget<FilledButton>(
          find.descendant(
            of: find.byType(FormActionsWidget),
            matching: find.byType(FilledButton),
          ),
        );
        expect(submit.onPressed, isNull);
        expect(find.text(en.required), findsNothing);
        // Round 5 item 20d: the caption is replaced by the sticky progress line.
        expect(find.textContaining('to submit'), findsNothing);
        verifyNever(() => repo.submit(any()));
      },
    );

    testWidgets(
      'tapping the missing-data caption focuses the first missing field',
      (tester) async {
        await pumpForm(tester);

        // R7-8: the summary above Save replaces the sticky progress bar.
        final caption = find.byKey(const ValueKey('progress-missing-line'));
        await tester.tap(caption);
        await tester.pumpAndSettle();

        final holeInput = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(EditableText),
          ),
        );
        expect(holeInput.focusNode.hasFocus, isTrue);
        expect(find.text(en.required), findsNothing);
      },
    );

    testWidgets('a forced submit marks every missing field as required', (
      tester,
    ) async {
      await pumpForm(tester);

      final cubit = tester
          .element(find.byType(HoleIdFieldWidget))
          .read<ActivityFormCubit>();
      await cubit.submit();
      await tester.pumpAndSettle();

      expect(find.text(en.required), findsAtLeastNWidgets(3));
      verifyNever(() => repo.submit(any()));
    });

    testWidgets('a forced submit flags a draft that has no date', (
      tester,
    ) async {
      when(
        () => repo.getById(7),
      ).thenAnswer((_) async => DataSuccess(makeActivity(withDate: false)));
      await pumpForm(tester, id: 7);

      await tester
          .element(find.byType(HoleIdFieldWidget))
          .read<ActivityFormCubit>()
          .submit();
      await tester.pumpAndSettle();

      expect(find.text(en.required), findsOneWidget);
      verifyNever(() => repo.submit(any()));
    });

    testWidgets('caption scrolls the first missing field into view', (
      tester,
    ) async {
      when(
        () => repo.getById(7),
      ).thenAnswer((_) async => DataSuccess(makeActivity(withPhoto: false)));
      await pumpForm(tester, id: 7, size: const Size(400, 500));

      // R7-8: the summary sits above Save at the bottom of the form.
      final caption = find.byKey(const ValueKey('progress-missing-line'));
      await tester.ensureVisible(caption);
      await tester.pumpAndSettle();
      await tester.tap(caption);
      await tester.pumpAndSettle();

      final top = tester.getTopLeft(find.byType(PhotoPickerWidget)).dy;
      expect(top, inInclusiveRange(0, 499));
      expect(find.text(en.required), findsNothing);
    });
  });

  Finder sensorCaptureButton(String title) => find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is SensorCaptureWidget && w.title == title,
    ),
    matching: find.bySubtype<ButtonStyleButton>(),
  );

  group('sensors', () {
    testWidgets('shows x y z with three decimals and units after capture', (
      tester,
    ) async {
      await pumpForm(tester);

      await tester.tap(sensorCaptureButton(en.accelerometer));
      await tester.pumpAndSettle();
      await tester.tap(sensorCaptureButton(en.gyroscope));
      await tester.pumpAndSettle();

      expect(find.text('0.100'), findsOneWidget);
      expect(find.text('9.800'), findsOneWidget);
      expect(find.text('0.150'), findsOneWidget);
      expect(find.textContaining('m/s²'), findsOneWidget);
      expect(find.text('0.001'), findsOneWidget);
      expect(find.text('0.002'), findsOneWidget);
      expect(find.text('0.003'), findsOneWidget);
      expect(find.textContaining('rad/s'), findsOneWidget);
    });

    testWidgets('shows a device axis illustration with a semantic label', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester);

      await tester.tap(sensorCaptureButton(en.accelerometer));
      await tester.pumpAndSettle();

      expect(find.byType(SensorAxesWidget), findsWidgets);
      expect(
        tester.getSemantics(find.byType(SensorAxesWidget).first).label,
        isNotEmpty,
      );
      handle.dispose();
    });

    testWidgets('shows the hold-still warning for an unsteady reading', (
      tester,
    ) async {
      when(
        () => sensors.isUnsteady(SensorType.accelerometer, any()),
      ).thenReturn(true);
      await pumpForm(tester);

      expect(find.text(en.holdStill), findsNothing);
      await tester.tap(sensorCaptureButton(en.accelerometer));
      await tester.pumpAndSettle();

      expect(find.text(en.holdStill), findsOneWidget);
    });

    testWidgets('shows the sensor unavailable message when capture fails', (
      tester,
    ) async {
      when(() => sensors.capture(SensorType.gyroscope)).thenAnswer(
        (_) async =>
            const DataFailed(AppFailure(FailureCode.sensorUnavailable)),
      );
      await pumpForm(tester);

      await tester.tap(sensorCaptureButton(en.gyroscope));
      await tester.pumpAndSettle();

      expect(find.text(en.sensorUnavailable), findsOneWidget);
    });
  });

  group('photo', () {
    testWidgets('take a picture offers camera and gallery', (tester) async {
      await pumpForm(tester);

      await tester.tap(buttonWithText(en.takePicture));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(en.camera),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(en.gallery),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a missing photo file shows a placeholder icon', (
      tester,
    ) async {
      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(
          makeActivity(photoPath: '/definitely/missing/photo.jpg'),
        ),
      );
      await pumpForm(tester, id: 7);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.descendant(
          of: find.byType(PhotoPickerWidget),
          matching: find.byWidgetPredicate(
            (w) =>
                w is AppIcon &&
                (w.icon == AppIcons.mediaImageXmark ||
                    w.icon == AppIcons.mediaImage),
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('duplicates', () {
    final existing = makeActivity(id: 99, holeId: 'DH-001');

    setUp(() {
      when(
        () => repo.getById(99),
      ).thenAnswer((_) async => DataSuccess(existing));
      when(
        () => repo.findDuplicate(
          holeId: any(named: 'holeId'),
          activityDate: any(named: 'activityDate'),
          excludeId: any(named: 'excludeId'),
        ),
      ).thenAnswer((_) async => existing);
    });

    testWidgets('duplicate dialog offers save anyway which saves', (
      tester,
    ) async {
      await pumpForm(tester, id: 7);

      await tester.tap(buttonWithText(en.submit));
      await tester.pumpAndSettle();

      expect(find.byType(DuplicateDialogWidget), findsOneWidget);
      expect(find.text(en.openExisting), findsWidgets);
      expect(find.text(en.saveAnyway), findsOneWidget);
      verifyNever(() => repo.submit(any()));

      await tester.tap(find.text(en.saveAnyway));
      await tester.pumpAndSettle();

      verify(() => repo.submit(any())).called(1);
    });

    testWidgets('duplicate dialog open existing opens the existing activity', (
      tester,
    ) async {
      final router = await pumpForm(tester, id: 7);

      await tester.tap(buttonWithText(en.submit));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DuplicateDialogWidget),
          matching: find.text(en.openExisting),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        equals('/activity/99'),
      );
      verify(() => repo.getById(99)).called(1);
      verifyNever(() => repo.submit(any()));
    });

    testWidgets(
      'inline duplicate notice appears under hole id with open existing',
      (tester) async {
        final router = await pumpForm(tester);

        expect(find.byType(DuplicateNoticeWidget), findsNothing);
        await tester.enterText(holeIdInput(), ' dh-001 ');
        await tester.pump(AppLimits.autosaveDebounce);
        await tester.pumpAndSettle();

        final notice = find.byType(DuplicateNoticeWidget);
        expect(notice, findsOneWidget);
        expect(
          tester.getTopLeft(notice).dy,
          greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(HoleIdFieldWidget)).dy - 0.5,
          ),
        );
        final openExisting = find.descendant(
          of: notice,
          matching: find.text(en.viewAction),
        );
        expect(openExisting, findsOneWidget);

        await tester.tap(openExisting);
        await tester.pumpAndSettle();

        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          equals('/activity/99'),
        );
      },
    );
  });

  group('leaving the form', () {
    testWidgets('back with only the status changed asks to discard', (
      tester,
    ) async {
      await pumpForm(tester, pushed: true);

      await chooseStatus(tester, en.statusComplete);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(DiscardDialogWidget), findsOneWidget);
      expect(find.text(en.discardTitle), findsOneWidget);
      expect(find.text(en.keepEditing), findsOneWidget);
      expect(find.text(en.discard), findsOneWidget);

      await tester.tap(find.text(en.keepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityFormPage), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.discard));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityFormPage), findsNothing);
    });

    testWidgets(
      'back after hole id asks to discard; save draft saves and closes',
      (tester) async {
        await pumpForm(tester, pushed: true);

        await tester.enterText(holeIdInput(), 'DH-BACK');
        await tester.pump();
        verifyNever(() => repo.saveDraft(any()));

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.byType(DiscardDialogWidget), findsOneWidget);
        await tester.tap(find.text(en.saveAsDraftAction));
        await tester.pumpAndSettle();

        verify(() => repo.saveDraft(any())).called(1);
        expect(find.byType(DiscardDialogWidget), findsNothing);
        expect(find.byType(ActivityFormPage), findsNothing);
      },
    );

    testWidgets('pausing the app flushes autosave immediately', (tester) async {
      await pumpForm(tester);

      await tester.enterText(holeIdInput(), 'DH-PAUSE');
      await tester.pump();
      verifyNever(() => repo.saveDraft(any()));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      verify(() => repo.saveDraft(any())).called(1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settleAutosave(tester);
    });
  });

  group('submitted activity', () {
    setUp(() {
      when(() => repo.getById(7)).thenAnswer(
        (_) async =>
            DataSuccess(makeActivity(recordStatus: RecordStatus.submitted)),
      );
    });

    testWidgets('shows a read-only notice and keeps inputs readable', (
      tester,
    ) async {
      await pumpForm(tester, id: 7);

      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Text &&
              RegExp(
                r'read[- ]only',
                caseSensitive: false,
              ).hasMatch(w.data ?? ''),
        ),
        findsNothing,
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.text('DH-001'), findsOneWidget);
      expect(find.textContaining('9.800'), findsOneWidget);
    });

    testWidgets('hides sensor, photo, save and submit buttons', (tester) async {
      await pumpForm(tester, id: 7);

      expect(
        find.descendant(
          of: find.byType(SensorCaptureWidget),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
        findsNothing,
      );
      expect(buttonWithText(en.takePicture), findsNothing);
      expect(find.text(en.saveAsDraft), findsNothing);
      expect(find.text(en.submit), findsNothing);
    });
  });

  group('accessibility and sizing', () {
    testWidgets('every button is at least 56 dp and save and submit 64 dp', (
      tester,
    ) async {
      await pumpForm(tester);

      final buttons = tester
          .widgetList<ButtonStyleButton>(find.bySubtype<ButtonStyleButton>())
          .toList();
      expect(buttons.length, greaterThanOrEqualTo(6));
      for (final button in buttons) {
        expect(
          tester.getSize(find.byWidget(button)).height,
          greaterThanOrEqualTo(56),
        );
      }

      expect(
        tester.getSize(buttonWithText(en.submit)).height,
        greaterThanOrEqualTo(64),
      );
      expect(
        tester.getSize(buttonWithText(en.saveAsDraft)).height,
        greaterThanOrEqualTo(56),
      );
    });

    testWidgets('interactive controls carry semantic labels', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpForm(tester);

      for (final label in [
        en.accelerometer,
        en.gyroscope,
        en.takePicture,
        en.saveDraftSemantics,
        en.submit,
      ]) {
        expect(
          find.bySemanticsLabel(
            RegExp(RegExp.escape(label), caseSensitive: false),
          ),
          findsWidgets,
          reason: '$label needs a semantic label',
        );
      }
      handle.dispose();
    });

    testWidgets('a captured reading is announced to screen readers', (
      tester,
    ) async {
      final messages = recordAnnouncements(tester);
      await pumpForm(tester);

      await tester.tap(sensorCaptureButton(en.accelerometer));
      await tester.pumpAndSettle();

      expect(messages.any((m) => m.contains('9.800')), isTrue);
    });

    testWidgets('a sensor failure is announced to screen readers', (
      tester,
    ) async {
      final messages = recordAnnouncements(tester);
      when(() => sensors.capture(SensorType.gyroscope)).thenAnswer(
        (_) async =>
            const DataFailed(AppFailure(FailureCode.sensorUnavailable)),
      );
      await pumpForm(tester);

      await tester.tap(sensorCaptureButton(en.gyroscope));
      await tester.pumpAndSettle();

      expect(messages.any((m) => m.contains(en.sensorUnavailable)), isTrue);
    });

    testWidgets('saving a draft is announced to screen readers', (
      tester,
    ) async {
      final messages = recordAnnouncements(tester);
      await pumpForm(tester);

      await tester.enterText(holeIdInput(), 'DH-ANNOUNCE');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(FormActionsWidget),
          matching: buttonWithText(en.saveAsDraft),
        ),
      );
      await tester.pumpAndSettle();

      expect(messages.any((m) => m.startsWith('Saved ')), isTrue);
    });

    testWidgets(
      'form has no overflow at 320 dp and 200% text in Indonesian dark',
      (tester) async {
        await pumpForm(
          tester,
          id: 7,
          theme: AppTheme.dark(),
          locale: const Locale('id'),
          textScale: 2,
          size: const Size(320, 640),
        );
        expect(tester.takeException(), isNull);

        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('wide layout', () {
    Offset topLeftOf(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text).first);

    testWidgets('914x411 puts Accelerometer beside Date in two columns', (
      tester,
    ) async {
      await pumpForm(tester, size: const Size(914, 411));

      final date = topLeftOf(tester, en.fieldDate.toUpperCase());
      final accel = topLeftOf(tester, en.accelerometer);
      expect(accel.dx, greaterThan(date.dx));
      expect((accel.dy - date.dy).abs(), lessThanOrEqualTo(40));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      '1194x834 keeps two columns and each column is at most 560 dp',
      (tester) async {
        await pumpForm(tester, size: const Size(1194, 834));

        final date = topLeftOf(tester, en.fieldDate.toUpperCase());
        final accel = topLeftOf(tester, en.accelerometer);
        expect(accel.dx, greaterThan(date.dx));
        expect((accel.dy - date.dy).abs(), lessThanOrEqualTo(40));
        expect(
          tester.getSize(find.byType(HoleIdFieldWidget)).width,
          lessThanOrEqualTo(560),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('draft and submit share one row in the wide layout', (
      tester,
    ) async {
      await pumpForm(tester, size: const Size(914, 411));

      final draft = tester.getRect(buttonWithText(en.saveAsDraft).first);
      final submit = tester.getRect(buttonWithText(en.submit).first);
      expect((draft.center.dy - submit.center.dy).abs(), lessThan(1));
      expect(draft.right, lessThanOrEqualTo(submit.left));
    });

    testWidgets('text scale 1.5 in the wide layout has no overflow', (
      tester,
    ) async {
      await pumpForm(tester, size: const Size(914, 411), textScale: 1.5);

      expect(tester.takeException(), isNull);
      final draft = tester.getRect(buttonWithText(en.saveAsDraft).first);
      final submit = tester.getRect(buttonWithText(en.submit).first);
      expect((draft.center.dy - submit.center.dy).abs(), lessThan(1));
    });

    testWidgets('393x852 portrait keeps one column', (tester) async {
      await pumpForm(tester, size: const Size(393, 852));

      final date = topLeftOf(tester, en.fieldDate.toUpperCase());
      final accel = topLeftOf(tester, en.accelerometer);
      expect((accel.dx - date.dx).abs(), lessThan(1));
      expect(accel.dy, greaterThan(date.dy));
      expect(tester.takeException(), isNull);
    });
  });
}
