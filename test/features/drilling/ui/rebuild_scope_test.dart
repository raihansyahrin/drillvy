import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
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
import 'package:drillvy/core/widgets/app_icon.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _activity({
  required int id,
  required RecordStatus status,
}) {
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
  late _MockSensorService sensors;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> drafts;
  late StreamController<List<DrillingActivityModel>> submitted;

  final en = lookupAppLocalizations(const Locale('en'));
  final now = DateTime(2026, 12, 8, 10, 30);
  final today = DateUtils.dateOnly(now);

  final accelReading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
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
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => sensors.capture(SensorType.accelerometer),
    ).thenAnswer((_) async => DataSuccess(accelReading));
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn((pitchDeg: 1.2, rollDeg: 3.4));
  });

  tearDown(() async {
    await drafts.close();
    await submitted.close();
  });

  Future<void> pumpForm(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/activity/new',
      routes: [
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
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpHome(WidgetTester tester) async {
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
            theme: AppTheme.dark(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('R15 / S7 Rebuild discipline proof', () {
    testWidgets(
      'ActivityCardWidget is StatelessWidget and pressing it preserves card content instances',
      (tester) async {
        final draft = _activity(id: 1, status: RecordStatus.draft);
        final card = ActivityCardWidget(activity: draft, onTap: () {});
        expect(card, isA<StatelessWidget>());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            locale: const Locale('id'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: card),
          ),
        );
        await tester.pumpAndSettle();

        final holeTextBefore = tester.widget<Text>(find.text('DH-1'));
        final chevronFinder = find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.navArrowRight,
        );
        final chevronBefore = tester.widget<AppIcon>(chevronFinder);

        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(ActivityCardWidget)),
        );
        await tester.pump();

        final holeTextAfter = tester.widget<Text>(find.text('DH-1'));
        final chevronAfter = tester.widget<AppIcon>(chevronFinder);
        expect(identical(holeTextBefore, holeTextAfter), isTrue);
        expect(identical(chevronBefore, chevronAfter), isTrue);

        await gesture.up();
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'typing in Hole ID preserves date, sensor, photo, and status widget instances',
      (tester) async {
        await pumpForm(tester);

        final dateBefore = tester.widget<DateFieldWidget>(
          find.byType(DateFieldWidget),
        );
        final accelFinder = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == en.accelerometer,
        );
        final gyroFinder = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == en.gyroscope,
        );
        final accelBefore = tester.widget<SensorCaptureWidget>(accelFinder);
        final gyroBefore = tester.widget<SensorCaptureWidget>(gyroFinder);
        final photoBefore = tester.widget<PhotoPickerWidget>(
          find.byType(PhotoPickerWidget),
        );
        final statusBefore = tester.widget<WorkStatusDropdownWidget>(
          find.byType(WorkStatusDropdownWidget),
        );

        await tester.enterText(
          find.descendant(
            of: find.byType(HoleIdFieldWidget),
            matching: find.byType(TextField),
          ),
          'BH-42',
        );
        await tester.pump();

        expect(
          identical(
            dateBefore,
            tester.widget<DateFieldWidget>(find.byType(DateFieldWidget)),
          ),
          isTrue,
        );
        expect(
          identical(
            accelBefore,
            tester.widget<SensorCaptureWidget>(accelFinder),
          ),
          isTrue,
        );
        expect(
          identical(gyroBefore, tester.widget<SensorCaptureWidget>(gyroFinder)),
          isTrue,
        );
        expect(
          identical(
            photoBefore,
            tester.widget<PhotoPickerWidget>(find.byType(PhotoPickerWidget)),
          ),
          isTrue,
        );
        expect(
          identical(
            statusBefore,
            tester.widget<WorkStatusDropdownWidget>(
              find.byType(WorkStatusDropdownWidget),
            ),
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'capturing accelerometer rebuilds only the accelerometer subtree',
      (tester) async {
        await pumpForm(tester);

        final dateBefore = tester.widget<DateFieldWidget>(
          find.byType(DateFieldWidget),
        );
        final holeBefore = tester.widget<HoleIdFieldWidget>(
          find.byType(HoleIdFieldWidget),
        );
        final accelFinder = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == en.accelerometer,
        );
        final gyroFinder = find.byWidgetPredicate(
          (w) => w is SensorCaptureWidget && w.title == en.gyroscope,
        );
        final accelBefore = tester.widget<SensorCaptureWidget>(accelFinder);
        final gyroBefore = tester.widget<SensorCaptureWidget>(gyroFinder);
        final photoBefore = tester.widget<PhotoPickerWidget>(
          find.byType(PhotoPickerWidget),
        );
        final statusBefore = tester.widget<WorkStatusDropdownWidget>(
          find.byType(WorkStatusDropdownWidget),
        );

        await tester.tap(
          find.descendant(
            of: accelFinder,
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          identical(
            accelBefore,
            tester.widget<SensorCaptureWidget>(accelFinder),
          ),
          isFalse,
        );
        expect(
          identical(gyroBefore, tester.widget<SensorCaptureWidget>(gyroFinder)),
          isTrue,
        );
        expect(
          identical(
            dateBefore,
            tester.widget<DateFieldWidget>(find.byType(DateFieldWidget)),
          ),
          isTrue,
        );
        expect(
          identical(
            holeBefore,
            tester.widget<HoleIdFieldWidget>(find.byType(HoleIdFieldWidget)),
          ),
          isTrue,
        );
        expect(
          identical(
            photoBefore,
            tester.widget<PhotoPickerWidget>(find.byType(PhotoPickerWidget)),
          ),
          isTrue,
        );
        expect(
          identical(
            statusBefore,
            tester.widget<WorkStatusDropdownWidget>(
              find.byType(WorkStatusDropdownWidget),
            ),
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'updating submitted list preserves Offline tab count widget instance',
      (tester) async {
        await pumpHome(tester);
        drafts.add([_activity(id: 1, status: RecordStatus.draft)]);
        submitted.add([_activity(id: 2, status: RecordStatus.submitted)]);
        await tester.pumpAndSettle();

        final offlineCountFinder = find.descendant(
          of: find.byType(TabBar),
          matching: find.text('1'),
        );
        final offlineCountBefore = tester.widget<Text>(
          offlineCountFinder.first,
        );

        submitted.add([
          _activity(id: 2, status: RecordStatus.submitted),
          _activity(id: 3, status: RecordStatus.submitted),
        ]);
        await tester.pumpAndSettle();

        final offlineCountAfter = tester.widget<Text>(
          find
              .descendant(of: find.byType(TabBar), matching: find.text('1'))
              .first,
        );
        expect(identical(offlineCountBefore, offlineCountAfter), isTrue);
      },
    );
  });
}
