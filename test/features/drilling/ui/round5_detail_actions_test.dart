import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

// Round 5 items 8, 9, 12 on the read-only detail screen.
// 8: no bottom Ubah/Hapus bar; Edit and Delete icons in the AppBar (56 dp).
// 9: no "Draf · diubah ..." header chip.
// 12: after delete the app goes to Home list (/?tab=offline) every time.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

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
  final id = lookupAppLocalizations(const Locale('id'));
  final draft = _activity(status: RecordStatus.draft);
  final sent = _activity(status: RecordStatus.submitted, id: 2);

  setUpAll(() {
    registerFallbackValue(draft);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(draft));
    when(() => repo.getById(2)).thenAnswer((_) async => DataSuccess(sent));
    when(
      () => repo.deleteDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => Stream.value(const []));
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => Stream.value(const []));
  });

  Future<GoRouter> pumpRoutes(
    WidgetTester tester, {
    required String initialLocation,
    bool pushFromHome = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: pushFromHome ? '/' : initialLocation,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) => Scaffold(
            body: Column(
              children: [
                Text('home tab ${state.uri.queryParameters['tab'] ?? 'none'}'),
                if (pushFromHome) const Text('home root'),
              ],
            ),
          ),
        ),
        GoRoute(
          path: '/activity/:id',
          builder: (_, state) =>
              ActivityFormPage(id: int.parse(state.pathParameters['id']!)),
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
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('id'),
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (pushFromHome) {
      router.push(initialLocation);
      await tester.pumpAndSettle();
    }
    return router;
  }

  Finder appBarAction(String tooltip) => find.descendant(
    of: find.byType(AppBar),
    matching: find.byTooltip(tooltip),
  );

  testWidgets('draft detail has no bottom Ubah/Hapus bar', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(Scaffold),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
      findsNothing,
    );
  });

  testWidgets('draft detail shows Edit and Delete icons in the AppBar', (
    tester,
  ) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    for (final tooltip in [id.editAction, id.deleteAction]) {
      expect(appBarAction(tooltip), findsOneWidget, reason: tooltip);
      final size = tester.getSize(appBarAction(tooltip));
      expect(size.width, greaterThanOrEqualTo(56), reason: '$tooltip width');
      expect(size.height, greaterThanOrEqualTo(56), reason: '$tooltip height');
    }
    final trash = find.byWidgetPredicate(
      (w) => w is AppIcon && w.icon == AppIcons.trash,
    );
    expect(trash, findsOneWidget);
    expect(
      tester.widget<AppIcon>(trash).color,
      AppTheme.dark().extension<AppTokens>()!.destructive,
    );
  });

  testWidgets('submitted detail has no Edit or Delete actions', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/2');

    expect(appBarAction(id.editAction), findsNothing);
    expect(appBarAction(id.deleteAction), findsNothing);
    expect(find.text('Ubah'), findsNothing);
    expect(find.text('Hapus'), findsNothing);
  });

  // Round 5 item 15: empty states in the read-only detail.
  testWidgets('draft detail without photo or sensors shows empty states', (
    tester,
  ) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    expect(find.text('Belum ada foto'), findsOneWidget);
    expect(find.text('Belum diambil'), findsWidgets);
  });

  testWidgets('draft detail with photo and sensor data shows no empty states', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 8, 10, 30);
    final captured = DrillingActivityModel(
      id: 3,
      uuid: 'uuid-3',
      holeId: 'DH-09',
      activityDate: DateTime(2026, 12, 8),
      workStatus: WorkStatus.complete,
      photoPath: '/nonexistent/photo.jpg',
      accelerometer: SensorReadingModel(
        x: 0.1,
        y: 0.2,
        z: 9.8,
        stdDev: 0.01,
        capturedAt: now,
      ),
      gyroscope: SensorReadingModel(
        x: 0.01,
        y: 0.02,
        z: 0.03,
        stdDev: 0.01,
        capturedAt: now,
      ),
      recordStatus: RecordStatus.draft,
      createdAt: now,
      updatedAt: now,
      submittedAt: null,
    );
    when(() => repo.getById(3)).thenAnswer((_) async => DataSuccess(captured));

    await pumpRoutes(tester, initialLocation: '/activity/3');

    expect(find.text('Belum ada foto'), findsNothing);
    expect(find.text('Belum diambil'), findsNothing);
  });

  testWidgets('detail header shows no "diubah" draft chip', (tester) async {
    await pumpRoutes(tester, initialLocation: '/activity/1');

    expect(find.textContaining('diubah'), findsNothing);
    expect(find.textContaining('·'), findsNothing);
  });

  testWidgets('after delete from the detail, the app shows Home list', (
    tester,
  ) async {
    final router = await pumpRoutes(tester, initialLocation: '/activity/1');

    await tester.tap(appBarAction(id.deleteAction));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text(id.deleteAction),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => repo.deleteDraft(1)).called(1);
    expect(find.byType(ActivityFormPage), findsNothing);
    expect(find.text('home tab offline'), findsOneWidget);
    expect(
      router.routeInformationProvider.value.uri.toString(),
      '/?tab=offline',
    );
  });

  testWidgets(
    'after delete from a pushed detail, the app still goes to Home list',
    (tester) async {
      final router = await pumpRoutes(
        tester,
        initialLocation: '/activity/1',
        pushFromHome: true,
      );
      expect(find.text('home root', skipOffstage: false), findsOneWidget);

      await tester.tap(appBarAction(id.deleteAction));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppDialog),
          matching: find.text(id.deleteAction),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ActivityFormPage), findsNothing);
      expect(
        router.routeInformationProvider.value.uri.toString(),
        '/?tab=offline',
      );
    },
  );
}
