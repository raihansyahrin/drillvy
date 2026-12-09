import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/error_log_service.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/settings/ui/pages/error_log_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

// Round 4 detail flow: B8 read-only detail with separate Ubah / Hapus,
// B6 shimmer instead of spinners while loading.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

class _MockErrorLogService extends Mock implements ErrorLogService {}

DrillingActivityModel _activity({required RecordStatus status, int id = 1}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-07',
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
  late _MockErrorLogService errorLog;

  final draft = _activity(status: RecordStatus.draft);
  final sent = _activity(status: RecordStatus.submitted, id: 2);

  setUpAll(() {
    registerFallbackValue(draft);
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
    sensors = _MockSensorService();
    images = _MockImageService();
    errorLog = _MockErrorLogService();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(draft));
    when(() => repo.getById(2)).thenAnswer((_) async => DataSuccess(sent));
    when(
      () => repo.deleteDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => Stream.value(const []));
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => Stream.value(const []));
  });

  Future<void> pumpRoutes(
    WidgetTester tester, {
    String initialLocation = '/',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const HomePage()),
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
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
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
            locale: const Locale('id'),
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tapping a draft opens a read-only detail with Ubah and Hapus', (
    tester,
  ) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    expect(find.text('Detail catatan'), findsOneWidget);
    expect(find.byTooltip('Ubah'), findsOneWidget);
    expect(find.byTooltip('Hapus'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Ubah opens the edit route for the draft', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah draf'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('a submitted record has neither Ubah nor Hapus', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/2');

    expect(find.text('Detail catatan'), findsOneWidget);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  testWidgets('Hapus asks to confirm, then deletes the draft', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus draf DH-07?'), findsOneWidget);

    await tester.tap(
      find.descendant(of: find.byType(AppDialog), matching: find.text('Hapus')),
    );
    await tester.pumpAndSettle();

    verify(() => repo.deleteDraft(1)).called(1);
  });

  // Restores the accessibility coverage the old card delete button had
  // (>= 56 dp hit area and a semantic label), now on the detail screen.
  testWidgets('Ubah and Hapus on the draft detail are >= 56 dp and labelled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpRoutes(tester, initialLocation: '/activity/1');

    for (final label in ['Ubah', 'Hapus']) {
      final size = tester.getSize(find.byTooltip(label));
      expect(size.height, greaterThanOrEqualTo(56), reason: '$label height');
      expect(size.width, greaterThanOrEqualTo(56), reason: '$label width');
      expect(find.bySemanticsLabel(RegExp(label)), findsWidgets);
    }
    handle.dispose();
  });

  testWidgets('form shows an AppSkeleton and no spinner while loading', (
    tester,
  ) async {
    final pending = Completer<DataState<DrillingActivityModel>>();
    when(() => repo.getById(3)).thenAnswer((_) => pending.future);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ActivityFormPage(id: 3),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(AppSkeletonScope), findsOneWidget);

    pending.complete(DataSuccess(_activity(status: RecordStatus.draft, id: 3)));
    await tester.pumpAndSettle();
  });

  testWidgets('error log page shows a skeleton, not a spinner, while loading', (
    tester,
  ) async {
    final pending = Completer<List<String>>();
    when(() => errorLog.readAll()).thenAnswer((_) => pending.future);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<ErrorLogService>.value(
        value: errorLog,
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('id'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ErrorLogPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(AppSkeletonScope), findsOneWidget);

    pending.complete(const <String>[]);
    await tester.pumpAndSettle();
  });
}
