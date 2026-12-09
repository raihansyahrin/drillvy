import 'dart:io';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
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

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final now = DateTime(2026, 12, 9, 10, 30);
  final today = DateUtils.dateOnly(now);

  final accelReading = SensorReadingModel(
    x: 5.0,
    y: -2.5,
    z: 25.0,
    stdDev: 0.04,
    capturedAt: now,
  );
  final gyroReading = SensorReadingModel(
    x: -1.25,
    y: 2.5,
    z: -12.0,
    stdDev: 0.01,
    capturedAt: now,
  );

  DrillingActivityModel makeActivity({
    int id = 7,
    String holeId = 'BH-07',
    DateTime? date,
    WorkStatus? workStatus = WorkStatus.complete,
    String? photoPath,
    SensorReadingModel? accel,
    SensorReadingModel? gyro,
  }) {
    return DrillingActivityModel(
      id: id,
      uuid: 'uuid-$id',
      holeId: holeId,
      activityDate: date,
      workStatus: workStatus,
      photoPath: photoPath,
      accelerometer: accel,
      gyroscope: gyro,
      recordStatus: RecordStatus.draft,
      createdAt: now,
      updatedAt: now,
      submittedAt: null,
    );
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    int? id,
    ThemeData? theme,
    Locale locale = const Locale('id'),
    double textScale = 1.0,
    Size size = const Size(800, 2400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: id == null ? '/activity/new' : '/activity/$id/edit',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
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
          theme: theme ?? AppTheme.dark(),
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

  group('S6 Form header, progress math, and typography', () {
    testWidgets(
      'app bar shows close X and centered 17 bold title; accent Simpan draf sits above Kirim',
      (tester) async {
        await pumpForm(
          tester,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );

        final appBar = find.byType(AppBar);
        expect(
          find.descendant(
            of: appBar,
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.xmark,
            ),
          ),
          findsOneWidget,
        );
        final titleText = tester.widget<Text>(
          find.descendant(of: appBar, matching: find.text('Aktivitas baru')),
        );
        expect(titleText.style?.fontSize, 17);
        expect(titleText.style?.fontWeight, FontWeight.bold);

        final saveText = tester.widget<Text>(
          find.descendant(
            of: find.byType(FormActionsWidget),
            matching: find.text('Simpan draf'),
          ),
        );
        expect(
          saveText.style?.color ??
              tester
                  .widget<TextButton>(
                    find.descendant(
                      of: appBar,
                      matching: find.byType(TextButton),
                    ),
                  )
                  .style
                  ?.foregroundColor
                  ?.resolve(<WidgetState>{}),
          AppTokens.dark.draftAccent,
        );
      },
    );

    // R7-8: the progress bar is gone; the summary above Save names the
    // unfilled cards and disappears when all six are filled.
    testWidgets('names the unfilled cards and hides when all 6 are filled', (
      tester,
    ) async {
      await pumpForm(tester, locale: const Locale('id'));
      expect(
        find.text('Belum: ID Lubang, Akselerometer, Giroskop, Foto, Status'),
        findsOneWidget,
      );

      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(
          makeActivity(
            holeId: 'BH-07',
            date: DateTime(2026, 12, 9),
            accel: accelReading,
            workStatus: WorkStatus.complete,
          ),
        ),
      );
      await pumpForm(tester, id: 7, locale: const Locale('id'));
      expect(find.text('Belum: Giroskop, Foto'), findsOneWidget);

      when(() => repo.getById(8)).thenAnswer(
        (_) async => DataSuccess(
          makeActivity(
            id: 8,
            holeId: 'BH-08',
            date: DateTime(2026, 12, 9),
            accel: accelReading,
            gyro: gyroReading,
            photoPath: '/tmp/core_BH08.jpg',
            workStatus: WorkStatus.complete,
          ),
        ),
      );
      await pumpForm(tester, id: 8, locale: const Locale('id'));
      expect(find.byKey(const ValueKey('progress-missing-line')), findsNothing);
    });
  });

  group('S6 Form fields, diverging bars, photo card, and sticky Kirim', () {
    testWidgets(
      'Hole ID uses 20 bold input and hides counter until near limit',
      (tester) async {
        await pumpForm(tester, locale: const Locale('id'));

        final field = tester.widget<TextField>(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
        );
        expect(field.style?.fontSize, 20);
        expect(field.style?.fontWeight, FontWeight.bold);
        expect(find.text('0/50'), findsNothing);
      },
    );

    testWidgets('Date field opens custom BottomSheet picker when tapped', (
      tester,
    ) async {
      await pumpForm(tester, locale: const Locale('id'));

      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(DatePickerDialog), findsNothing);
    });

    testWidgets(
      'sensor cards show Ambil data, tabular readouts, and clamped diverging bars',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpForm(tester, locale: const Locale('id'));

        expect(find.text('Ambil data'), findsNWidgets(2));

        final accelCard = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == 'Akselerometer',
        );
        final gyroCard = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == 'Giroskop',
        );

        await tester.tap(
          find.descendant(
            of: accelCard,
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: gyroCard,
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );
        await tester.pumpAndSettle();

        // Tabular figures 26 bold readouts.
        final xText = tester.widget<Text>(
          find.descendant(of: accelCard, matching: find.text('5.000')),
        );
        expect(xText.style?.fontSize, 22);
        expect(xText.style?.fontWeight, FontWeight.bold);
        expect(
          xText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Accelerometer: bubble level (CustomPaint) replaces the three bars.
        expect(
          find.descendant(
            of: accelCard,
            matching: find.byWidgetPredicate(
              (w) => w is CustomPaint && w.painter is IsometricAxesPainter,
            ),
          ),
          findsOneWidget,
        );
        // Gyroscope: three diverging bars, 8 dp high, scale 5.
        final gyroBars = find.descendant(
          of: gyroCard,
          matching: find.byType(DivergingAxisBar),
        );
        expect(gyroBars, findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          expect(tester.getSize(gyroBars.at(i)).height, 8);
          expect(tester.widget<DivergingAxisBar>(gyroBars.at(i)).scale, 5.0);
        }

        // Semantics label on sensor card summarizes X, Y, Z.
        expect(
          find.bySemanticsLabel(
            RegExp('Akselerometer.*5\\.00.*-2\\.50.*25\\.00'),
          ),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testWidgets(
      'DivergingAxisBar paints right orange for positive, left secondary for negative, and clamps',
      (tester) async {
        const track = Color(0xFF2A2A2A);
        const pos = Color(0xFFE8541A);
        const neg = Color(0xFFB3B3B3);
        const tick = Color(0x99B3B3B3);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  SizedBox(
                    width: 100,
                    child: DivergingAxisBar(
                      key: Key('pos-bar'),
                      value: 5.0,
                      scale: 10.0,
                      trackColor: track,
                      positiveColor: pos,
                      negativeColor: neg,
                      tickColor: tick,
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: DivergingAxisBar(
                      key: Key('neg-bar'),
                      value: -2.5,
                      scale: 10.0,
                      trackColor: track,
                      positiveColor: pos,
                      negativeColor: neg,
                      tickColor: tick,
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: DivergingAxisBar(
                      key: Key('clamp-bar'),
                      value: 25.0,
                      scale: 10.0,
                      trackColor: track,
                      positiveColor: pos,
                      negativeColor: neg,
                      tickColor: tick,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        expect(
          find.descendant(
            of: find.byKey(const Key('pos-bar')),
            matching: find.byType(CustomPaint),
          ),
          paints
            ..rrect(color: track)
            ..rrect(
              rrect: RRect.fromRectAndRadius(
                const Rect.fromLTWH(50, 0, 25, 6),
                const Radius.circular(3),
              ),
              color: pos,
            )
            ..rect(color: tick),
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('neg-bar')),
            matching: find.byType(CustomPaint),
          ),
          paints
            ..rrect(color: track)
            ..rrect(
              rrect: RRect.fromRectAndRadius(
                const Rect.fromLTWH(37.5, 0, 12.5, 6),
                const Radius.circular(3),
              ),
              color: neg,
            )
            ..rect(color: tick),
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('clamp-bar')),
            matching: find.byType(CustomPaint),
          ),
          paints
            ..rrect(color: track)
            ..rrect(
              rrect: RRect.fromRectAndRadius(
                const Rect.fromLTWH(50, 0, 50, 6),
                const Radius.circular(3),
              ),
              color: pos,
            )
            ..rect(color: tick),
        );
      },
    );

    testWidgets(
      'photo card shows Change photo action and NO filename or size text',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('photo_v3_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/core_BH07.jpg')..writeAsBytesSync([]);

        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(makeActivity(photoPath: file.path)),
        );
        await pumpForm(tester, id: 7, locale: const Locale('id'));

        expect(find.byType(PhotoPickerWidget), findsOneWidget);
        expect(find.textContaining('core_BH07.jpg'), findsNothing);
        expect(find.textContaining('KB'), findsNothing);
        expect(find.text('Ganti foto'), findsOneWidget);
        expect(find.text('Ganti'), findsNothing);
        expect(find.text('Hapus'), findsNothing);
        expect(find.bySemanticsLabel('Hapus foto'), findsOneWidget);
      },
    );

    testWidgets(
      'sticky Kirim capsule uses disabled palette when incomplete and orange with black text when 6/6 complete',
      (tester) async {
        await pumpForm(
          tester,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );

        final submitFinder = find.descendant(
          of: find.byType(FormActionsWidget),
          matching: find.byType(FilledButton),
        );
        expect(submitFinder, findsOneWidget);
        final incompleteBtn = tester.widget<ButtonStyleButton>(submitFinder);
        expect(
          incompleteBtn.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppTokens.dark.fieldFill,
        );
        expect(
          incompleteBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
          AppTokens.dark.textSecondary,
        );

        expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);
        expect(find.text('Wajib diisi'), findsNothing);

        final dir = Directory.systemTemp.createTempSync('kirim_ready_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/photo.jpg')..writeAsBytesSync([]);
        when(() => repo.getById(9)).thenAnswer(
          (_) async => DataSuccess(
            makeActivity(
              id: 9,
              holeId: 'BH-09',
              date: DateTime(2026, 12, 9),
              accel: accelReading,
              gyro: gyroReading,
              photoPath: file.path,
              workStatus: WorkStatus.complete,
            ),
          ),
        );
        await pumpForm(
          tester,
          id: 9,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
        );

        final completeBtn = tester.widget<ButtonStyleButton>(submitFinder);
        expect(
          completeBtn.style?.backgroundColor?.resolve(<WidgetState>{}),
          AppTokens.dark.primary,
        );
        expect(
          completeBtn.style?.foregroundColor?.resolve(<WidgetState>{}),
          AppTokens.dark.onPrimary,
        );
      },
    );
  });

  group('S8 Form 320 dp + 200% text no-overflow', () {
    testWidgets('dark Indonesian renders without overflow', (tester) async {
      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(
          makeActivity(
            date: DateTime(2026, 12, 9),
            accel: accelReading,
            gyro: gyroReading,
          ),
        ),
      );
      await pumpForm(
        tester,
        id: 7,
        theme: AppTheme.dark(),
        locale: const Locale('id'),
        textScale: 2.0,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('light English renders without overflow', (tester) async {
      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(
          makeActivity(
            date: DateTime(2026, 12, 9),
            accel: accelReading,
            gyro: gyroReading,
          ),
        ),
      );
      await pumpForm(
        tester,
        id: 7,
        theme: AppTheme.light(),
        locale: const Locale('en'),
        textScale: 2.0,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
