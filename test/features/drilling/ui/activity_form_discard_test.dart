import 'package:drift/native.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Discard restores the loaded draft (autosave kept); a discarded new form leaves no row.

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

class _MockSettingsService extends Mock implements SettingsService {}

class _MockDrillingRepository extends Mock implements DrillingRepository {}

void main() {
  late AppDatabase db;
  late DrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final now = DateTime.utc(2026, 12, 8, 9);
  final today = DateTime(2026, 12, 8);
  final reading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );
  // Waits past the 800 ms autosave debounce, plus margin for the DB write.
  Future<void> waitForAutosave() =>
      Future<void>.delayed(AppLimits.autosaveDebounce * 2);

  ActivityFormCubit createCubit() =>
      ActivityFormCubit(repo, sensors, images, clock: () => now);

  Future<DrillingActivityModel> stored(int id) async =>
      (await repo.getById(id) as DataSuccess<DrillingActivityModel>).data;

  Future<int> rowCount() async =>
      (await db.customSelect('SELECT id FROM drilling_activities').get())
          .length;

  Future<int> seedDraft() async {
    final result = await repo.saveDraft(
      ActivityDraftModel(
        holeId: 'DH-001',
        activityDate: today,
        workStatus: WorkStatus.complete,
        photoPath: '/photos/original.jpg',
        accelerometer: reading,
        gyroscope: reading,
      ),
    );
    return (result as DataSuccess<int>).data;
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DrillingRepository(db, clock: () => now, newUuid: () => 'uuid-1');
    sensors = _MockSensorService();
    images = _MockImageService();
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  tearDown(() async {
    await db.close();
  });

  group('cubit with a real database', () {
    test('discard restores the loaded draft after autosave ran', () async {
      final id = await seedDraft();
      final original = (await stored(id)).toDraft();
      final cubit = createCubit();
      await cubit.load(id);

      cubit.setHoleId('DH-CHANGED');
      await waitForAutosave();
      expect((await stored(id)).holeId, 'DH-CHANGED');
      expect(cubit.state.needsDiscardConfirm, isTrue);

      await cubit.discardChanges();

      expect((await stored(id)).toDraft(), equals(original));
      await cubit.close();
    });

    test('discard before autosave fires leaves the draft untouched', () async {
      final id = await seedDraft();
      final original = (await stored(id)).toDraft();
      final cubit = createCubit();
      await cubit.load(id);

      cubit.setHoleId('DH-PENDING');
      await cubit.discardChanges();
      await waitForAutosave();

      expect((await stored(id)).toDraft(), equals(original));
      await cubit.close();
    });

    test(
      'discard of a new activity deletes the row autosave inserted',
      () async {
        final cubit = createCubit();
        await cubit.load(null);

        cubit.setHoleId('DH-NEW');
        await waitForAutosave();
        expect(await rowCount(), 1);

        await cubit.discardChanges();

        expect(await rowCount(), 0);
        await cubit.close();
      },
    );

    test('a discarded new activity is not written by a late timer', () async {
      final cubit = createCubit();
      await cubit.load(null);

      cubit.setHoleId('DH-LATE');
      await cubit.discardChanges();
      await waitForAutosave();

      expect(await rowCount(), 0);
      await cubit.close();
    });

    test('save draft keeps the edits', () async {
      final id = await seedDraft();
      final cubit = createCubit();
      await cubit.load(id);

      cubit.setHoleId('DH-SAVED');
      await cubit.saveDraft();

      expect((await stored(id)).holeId, 'DH-SAVED');
      await cubit.close();
    });
  });

  group('app bar icon and discard on the page', () {
    late _MockDrillingRepository pageRepo;
    late _MockSettingsService settings;
    final en = lookupAppLocalizations(const Locale('en'));

    DrillingActivityModel makeActivity({
      RecordStatus recordStatus = RecordStatus.draft,
    }) => DrillingActivityModel(
      id: 7,
      uuid: 'uuid-7',
      holeId: 'DH-001',
      activityDate: today,
      workStatus: WorkStatus.complete,
      photoPath: '/photos/original.jpg',
      accelerometer: reading,
      gyroscope: reading,
      recordStatus: recordStatus,
      createdAt: now,
      updatedAt: now,
      submittedAt: recordStatus == RecordStatus.submitted ? now : null,
    );

    setUpAll(() {
      registerFallbackValue(ActivityDraftModel.empty);
      registerFallbackValue(DateTime(2026, 12, 8));
      registerFallbackValue(SensorType.accelerometer);
      registerFallbackValue(reading);
    });

    setUp(() {
      pageRepo = _MockDrillingRepository();
      settings = _MockSettingsService();
      when(
        () => pageRepo.findDuplicate(
          holeId: any(named: 'holeId'),
          activityDate: any(named: 'activityDate'),
          excludeId: any(named: 'excludeId'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => pageRepo.saveDraft(any()),
      ).thenAnswer((_) async => const DataSuccess(7));
      when(
        () => pageRepo.getById(7),
      ).thenAnswer((_) async => DataSuccess(makeActivity()));
      when(() => pageRepo.latestHoleId()).thenAnswer((_) async => null);
      when(
        () => settings.setPendingPhotoTarget(any()),
      ).thenAnswer((_) async {});
      when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
      when(() => sensors.tilt(any())).thenReturn((pitchDeg: 1.2, rollDeg: 3.4));
    });

    // Pushes the form on top of a home route, so a close can pop back to it.
    Future<void> pumpForm(WidgetTester tester, {int? id}) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('home route')),
          ),
          GoRoute(
            path: '/form',
            builder: (_, _) => ActivityFormPage(id: id),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<DrillingRepository>.value(value: pageRepo),
            RepositoryProvider<SensorService>.value(value: sensors),
            RepositoryProvider<ImageService>.value(value: images),
            RepositoryProvider<SettingsService>.value(value: settings),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      router.push('/form');
      await tester.pumpAndSettle();
    }

    Finder appBarIcon(AppIcons icon) => find.descendant(
      of: find.byType(AppBar),
      matching: find.byWidgetPredicate((w) => w is AppIcon && w.icon == icon),
    );

    testWidgets('existing draft shows a back chevron in the app bar', (
      tester,
    ) async {
      await pumpForm(tester, id: 7);

      expect(appBarIcon(AppIcons.navArrowLeft), findsOneWidget);
      expect(appBarIcon(AppIcons.xmark), findsNothing);
    });

    testWidgets('read-only submitted detail shows a back chevron and closes '
        'without a dialog', (tester) async {
      when(() => pageRepo.getById(7)).thenAnswer(
        (_) async =>
            DataSuccess(makeActivity(recordStatus: RecordStatus.submitted)),
      );
      await pumpForm(tester, id: 7);

      expect(appBarIcon(AppIcons.navArrowLeft), findsOneWidget);

      await tester.tap(appBarIcon(AppIcons.navArrowLeft));
      await tester.pumpAndSettle();

      expect(find.byType(DiscardDialogWidget), findsNothing);
      expect(find.text('home route'), findsOneWidget);
    });

    testWidgets('closing an edited draft asks; Discard restores the loaded '
        'row', (tester) async {
      await pumpForm(tester, id: 7);

      await tester.enterText(
        find.descendant(
          of: find.byType(HoleIdFieldWidget),
          matching: find.byType(TextField),
        ),
        'DH-CHANGED',
      );
      await tester.pump();
      await tester.tap(appBarIcon(AppIcons.navArrowLeft));
      await tester.pumpAndSettle();

      expect(find.byType(DiscardDialogWidget), findsOneWidget);
      await tester.tap(find.text(en.discard));
      await tester.pumpAndSettle();

      final restored =
          verify(() => pageRepo.saveDraft(captureAny())).captured.single
              as ActivityDraftModel;
      expect(restored.holeId, 'DH-001');
      expect(restored.id, 7);
      expect(find.text('home route'), findsOneWidget);
    });
  });
}
