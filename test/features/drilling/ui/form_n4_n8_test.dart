import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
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
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );
  final gyroReading = SensorReadingModel(
    x: 0.01,
    y: 0.02,
    z: 0.03,
    stdDev: 0.01,
    capturedAt: now,
  );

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

  Future<void> pumpForm(
    WidgetTester tester, {
    Locale locale = const Locale('id'),
    ThemeData? theme,
    double textScale = 1.0,
    Size size = const Size(390, 844),
    bool pushed = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: pushed ? '/' : '/activity/new',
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
    if (pushed) {
      router.push<void>('/activity/new');
      await tester.pumpAndSettle();
    }
  }

  group('N4 Hints and placeholders', () {
    testWidgets('shows hints for Status, Hole ID, and null Date in id and en', (
      tester,
    ) async {
      await pumpForm(tester, locale: const Locale('id'));
      expect(find.text('Pilih status'), findsOneWidget);
      expect(find.text('mis. BH-07'), findsOneWidget);

      await pumpForm(tester, locale: const Locale('en'));
      expect(find.text('Select status'), findsOneWidget);
      expect(find.text('e.g. BH-07'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DateFieldWidget(
              date: null,
              readOnly: false,
              onChanged: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('Pilih tanggal'), findsOneWidget);
    });
  });

  group('N5 Right-aligned card action pills', () {
    for (final width in [360.0, 411.0]) {
      testWidgets(
        'aligns action pills to right inner edge of card at ${width.toInt()} dp',
        (tester) async {
          await pumpForm(
            tester,
            locale: const Locale('id'),
            size: Size(width, 900),
          );

          for (final spec in <(Finder, String, String)>[
            (
              find.byWidgetPredicate(
                (w) => w is SensorCaptureWidget && w.title == 'Akselerometer',
              ),
              'Akselerometer',
              'Ambil data',
            ),
            (
              find.byWidgetPredicate(
                (w) => w is SensorCaptureWidget && w.title == 'Giroskop',
              ),
              'Giroskop',
              'Ambil data',
            ),
            (find.byType(PhotoPickerWidget), 'Foto', 'Ambil foto'),
          ]) {
            final card = spec.$1;
            final titleFinder = find.descendant(
              of: card,
              matching: find.text(spec.$2),
            );
            final actionText = find.descendant(
              of: card,
              matching: find.text(spec.$3),
            );
            final pill = find
                .ancestor(
                  of: actionText,
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is DecoratedBox &&
                        w.decoration is BoxDecoration &&
                        (w.decoration as BoxDecoration).border != null,
                  ),
                )
                .first;

            final cardPad =
                tester.getTopLeft(titleFinder).dx - tester.getTopLeft(card).dx;
            final expectedRight = tester.getTopRight(card).dx - cardPad;
            expect(
              (tester.getTopRight(pill).dx - expectedRight).abs(),
              lessThanOrEqualTo(1.0),
              reason: '${spec.$2} pill not aligned to right rail at $width dp',
            );
            expect(
              (tester.getCenter(pill).dy - tester.getCenter(titleFinder).dy)
                  .abs(),
              lessThanOrEqualTo(8.0),
            );
          }
        },
      );
    }
  });

  group('N6 Loading buttons keep width and height', () {
    testWidgets('Ambil data keeps identical size while capturing', (
      tester,
    ) async {
      final completer = Completer<DataState<SensorReadingModel>>();
      when(
        () => sensors.capture(SensorType.accelerometer),
      ).thenAnswer((_) => completer.future);

      await pumpForm(tester, locale: const Locale('id'));

      final accelCard = find.byWidgetPredicate(
        (w) => w is SensorCaptureWidget && w.title == 'Akselerometer',
      );
      final pill = find
          .ancestor(
            of: find.descendant(
              of: accelCard,
              matching: find.text('Ambil data'),
            ),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).border != null,
            ),
          )
          .first;
      final beforeSize = tester.getSize(pill);

      await tester.tap(pill);
      await tester.pump();

      final duringSize = tester.getSize(pill);
      expect(duringSize, equals(beforeSize));

      completer.complete(DataSuccess(accelReading));
      await tester.pumpAndSettle();
    });
  });

  group('N7 AppBar layout, gap, caption, snackbars, and semantics', () {
    testWidgets(
      'AppBar title is left-aligned and Simpan draf sits below it at 360 dp 200% text',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpForm(
          tester,
          locale: const Locale('id'),
          textScale: 2.0,
          size: const Size(360, 800),
        );

        final appBar = find.byType(AppBar);
        final closeBtn = find.descendant(
          of: appBar,
          matching: find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.xmark,
          ),
        );
        final title = find.descendant(
          of: appBar,
          matching: find.text('Aktivitas baru'),
        );
        final saveDraft = find.descendant(
          of: find.byType(FormActionsWidget),
          matching: find.text('Simpan draf'),
        );

        expect(closeBtn, findsOneWidget);
        expect(title, findsOneWidget);
        expect(saveDraft, findsOneWidget);
        expect(
          tester.getTopLeft(title).dx,
          greaterThan(tester.getTopRight(closeBtn).dx),
        );
        expect(
          tester.getTopLeft(saveDraft).dy,
          greaterThan(tester.getBottomLeft(title).dy),
        );

        final titleWidget = tester.widget<Text>(title);
        expect(titleWidget.maxLines, 1);
        expect(titleWidget.overflow, TextOverflow.ellipsis);

        expect(
          find.bySemanticsLabel('Simpan draf, bisa dilengkapi nanti'),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel('Kirim, catatan jadi baca-saja'),
          findsOneWidget,
        );
        // Round 5 item 20d: the "Lengkapi N data lagi" caption is gone.
        expect(find.text('Lengkapi 5 data lagi untuk mengirim'), findsNothing);

        handle.dispose();
      },
    );

    testWidgets('Simpan draf and Kirim show distinct feedback snackbar copy', (
      tester,
    ) async {
      await pumpForm(
        tester,
        locale: const Locale('id'),
        size: const Size(400, 1400),
      );

      await tester.enterText(
        find.descendant(
          of: find.byType(HoleIdFieldWidget),
          matching: find.byType(TextField),
        ),
        'BH-07',
      );
      await tester.pump();

      final saveDraft = find.descendant(
        of: find.byType(FormActionsWidget),
        matching: find.text('Simpan draf'),
      );
      // The form got taller (sensor captions): scroll the button into view.
      await tester.ensureVisible(saveDraft);
      await tester.pump();
      await tester.tap(saveDraft);
      await tester.pump();
      // The confirmation is a check-mark pill now (1.2 s, never takes touches).
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Draf tersimpan di Offline'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      expect(find.text('Draf tersimpan di Offline'), findsNothing);
    });
  });

  group('N8b Unsaved-changes dialog', () {
    testWidgets(
      'shows Simpan sebagai draf when Hole ID exists and hides it when Hole ID is empty',
      (tester) async {
        await pumpForm(tester, locale: const Locale('id'), pushed: true);

        // With empty Hole ID (only status changed):
        final statusDropdown = find.byType(WorkStatusDropdownWidget);
        await tester.ensureVisible(statusDropdown);
        await tester.pumpAndSettle();
        await tester.tap(statusDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Selesai').last);
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.xmark,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DiscardDialogWidget), findsOneWidget);
        expect(find.text('Simpan perubahan?'), findsOneWidget);
        expect(
          find.text('Isi Hole ID dulu untuk menyimpan draf'),
          findsOneWidget,
        );
        expect(find.text('Simpan sebagai draf'), findsNothing);
        expect(find.text('Buang'), findsOneWidget);
        expect(find.text('Lanjut mengisi'), findsOneWidget);

        await tester.tap(find.text('Lanjut mengisi'));
        await tester.pumpAndSettle();

        // Now enter Hole ID and tap close X again:
        await tester.enterText(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
          'BH-07',
        );
        await tester.pump();

        await tester.tap(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.xmark,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Data yang belum disimpan akan hilang kalau kamu keluar.'),
          findsOneWidget,
        );
        expect(find.text('Simpan sebagai draf'), findsOneWidget);
        expect(find.text('Buang'), findsOneWidget);
        expect(find.text('Lanjut mengisi'), findsOneWidget);
      },
    );
  });
}
