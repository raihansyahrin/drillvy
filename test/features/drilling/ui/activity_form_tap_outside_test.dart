import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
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

  final idL10n = lookupAppLocalizations(const Locale('id'));
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);

  final accelReading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  bool holeIdHasFocus(WidgetTester tester) =>
      tester.widget<TextField>(holeIdInput()).focusNode?.hasFocus ?? false;

  Future<void> pumpForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/activity/new',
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
          theme: AppTheme.light(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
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
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => sensors.capture(SensorType.accelerometer),
    ).thenAnswer((_) async => DataSuccess(accelReading));
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn((pitchDeg: 1.2, rollDeg: 3.4));
  });

  group('R12 Form tap-outside unfocus', () {
    testWidgets('Hole ID TextField wires onTapOutside', (tester) async {
      await pumpForm(tester);

      final field = tester.widget<TextField>(holeIdInput());
      expect(field.onTapOutside, isNotNull);
    });

    testWidgets(
      'focus Hole ID, tap blank area unfocuses, then focus again and tap Simpan draf still works',
      (tester) async {
        await pumpForm(tester);

        await tester.tap(holeIdInput());
        await tester.pump();
        expect(holeIdHasFocus(tester), isTrue);

        // Blank gutter right of the cards (Simpan draf now sits at the form end).
        await tester.tapAt(const Offset(792, 600));
        await tester.pump();
        expect(holeIdHasFocus(tester), isFalse);
        expect(
          FocusManager.instance.primaryFocus,
          isNot(tester.widget<TextField>(holeIdInput()).focusNode),
        );

        await tester.tap(holeIdInput());
        await tester.pump();
        expect(holeIdHasFocus(tester), isTrue);
        await tester.enterText(holeIdInput(), 'BH-42');
        await tester.pump();

        await tester.tap(find.text(idL10n.saveAsDraft).last);
        await tester.pumpAndSettle();

        verify(() => repo.saveDraft(any())).called(1);
        expect(find.text('home offline'), findsOneWidget);
      },
    );

    testWidgets('opening date picker, photo picker, or status dropdown unfocuses Hole ID', (
      tester,
    ) async {
      await pumpForm(tester);

      await tester.tap(holeIdInput());
      await tester.pump();
      expect(holeIdHasFocus(tester), isTrue);

      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);
      await tester.tap(
        find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(TextButton),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);

      await tester.tap(holeIdInput());
      await tester.pump();
      expect(holeIdHasFocus(tester), isTrue);

      await tester.tap(find.text(idL10n.takePicture));
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);

      await tester.tap(holeIdInput());
      await tester.pump();
      expect(holeIdHasFocus(tester), isTrue);

      await tester.tap(find.byType(WorkStatusDropdownWidget));
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);
      await tester.tap(find.text(idL10n.statusComplete).last);
      await tester.pumpAndSettle();
      expect(holeIdHasFocus(tester), isFalse);
    });
  });
}
