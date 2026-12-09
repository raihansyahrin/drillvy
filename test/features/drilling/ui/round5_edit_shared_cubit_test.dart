import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

// Round 5 item 10: with the ONE global form cubit (as in bootstrap), Edit on
// a draft detail must open an editable form, and Simpan/back must not leave
// the detail editable.
class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  testWidgets('Edit with the shared cubit opens an editable form', (
    tester,
  ) async {
    final repo = _MockDrillingRepository();
    final sensors = _MockSensorService();
    final images = _MockImageService();
    final now = DateTime(2026, 12, 8, 10, 30);
    final draft = DrillingActivityModel(
      id: 1,
      uuid: 'uuid-1',
      holeId: 'DH-07',
      activityDate: DateTime(2026, 12, 8),
      workStatus: WorkStatus.complete,
      photoPath: null,
      accelerometer: null,
      gyroscope: null,
      recordStatus: RecordStatus.draft,
      createdAt: now,
      updatedAt: now,
      submittedAt: null,
    );
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(draft));
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.latestHoleId()).thenAnswer((_) async => null);
    final formCubit = ActivityFormCubit(repo, sensors, images);
    final workspace = ActivityWorkspaceCubit();
    addTearDown(formCubit.close);
    addTearDown(workspace.close);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/activity/1',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(
          path: '/activity/:id',
          builder: (_, s) =>
              ActivityFormPage(id: int.parse(s.pathParameters['id']!)),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, s) =>
                  ActivityFormPage(id: int.parse(s.pathParameters['id']!)),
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
            BlocProvider<ActivityFormCubit>.value(value: formCubit),
            BlocProvider<ActivityWorkspaceCubit>.value(value: workspace),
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
    expect(find.text('Detail catatan'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.byTooltip('Ubah'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah draf'), findsOneWidget);
    expect(find.byType(TextField), findsWidgets);
    expect(formCubit.state.readOnly, isFalse);

    await tester.tap(
      find.byTooltip(
        MaterialLocalizations.of(
          tester.element(find.byType(Scaffold).first),
        ).backButtonTooltip,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Detail catatan'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(formCubit.state.readOnly, isTrue);
  });
}
