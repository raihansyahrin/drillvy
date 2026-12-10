import '../../../support/deps.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_workspace_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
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

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;
  late _MockSettingsService settings;

  final en = lookupAppLocalizations(const Locale('en'));
  final now = DateTime.now();

  DrillingActivityModel makeActivity({int id = 7, DateTime? date}) =>
      DrillingActivityModel(
        id: id,
        uuid: 'uuid-$id',
        holeId: 'DH-001',
        activityDate: date,
        workStatus: WorkStatus.complete,
        photoPath: null,
        accelerometer: null,
        gyroscope: null,
        recordStatus: RecordStatus.draft,
        createdAt: now,
        updatedAt: now,
        submittedAt: null,
      );

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(now);
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();
    settings = _MockSettingsService();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.getById(7)).thenAnswer(
      (_) async => DataSuccess(makeActivity(date: DateTime(2026, 12, 7))),
    );
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => images.pick(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => settings.setPendingPhotoTarget(any())).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    ValueNotifier<int?> id, {
    ActivityFormCubit? form,
    ActivityWorkspaceCubit? workspace,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget child = ValueListenableBuilder<int?>(
      valueListenable: id,
      builder: (_, value, _) => ActivityFormPage(id: value),
    );
    if (form != null) {
      child = BlocProvider<ActivityFormCubit>.value(value: form, child: child);
    }
    if (workspace != null) {
      child = BlocProvider<ActivityWorkspaceCubit>.value(
        value: workspace,
        child: child,
      );
    }
    await tester.pumpWidget(
      DepsScope(
        deps: [
          Dep<DrillingRepository>(repo),
          Dep<SensorService>(sensors),
          Dep<ImageService>(images),
          Dep<SettingsService>(settings),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [GoRoute(path: '/', builder: (_, _) => child)],
          ),
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a form that fails to load offers retry and then shows the activity',
    (tester) async {
      when(() => repo.getById(7)).thenAnswer(
        (_) async => const DataFailed<DrillingActivityModel>(
          AppFailure(FailureCode.database),
        ),
      );
      await pump(tester, ValueNotifier(7));
      expect(find.text(en.errorGeneric), findsWidgets);
      expect(find.text('DH-001'), findsNothing);

      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(makeActivity(date: DateTime(2026, 12, 7))),
      );
      await tester.tap(find.text(en.retry));
      await tester.pumpAndSettle();

      expect(find.text('DH-001'), findsOneWidget);
    },
  );

  testWidgets(
    'submit stays disabled without a date and shows no required text',
    (tester) async {
      when(
        () => repo.getById(7),
      ).thenAnswer((_) async => DataSuccess(makeActivity()));
      await pump(tester, ValueNotifier(7));

      final submit = tester.widget<FilledButton>(
        find.descendant(
          of: find.byType(FormActionsWidget),
          matching: find.byType(FilledButton),
        ),
      );
      expect(submit.onPressed, isNull);
      expect(find.text(en.required), findsNothing);
    },
  );

  testWidgets('saving a duplicate draft anyway saves the draft', (
    tester,
  ) async {
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer(
      (_) async => makeActivity(id: 99, date: DateTime(2026, 12, 7)),
    );
    await pump(tester, ValueNotifier(7));

    await tester.tap(
      find.descendant(
        of: find.byType(FormActionsWidget),
        matching: find.text(en.saveAsDraft),
      ),
    );
    await tester.pumpAndSettle();
    verifyNever(() => repo.saveDraft(any()));
    await tester.tap(find.text(en.saveAnyway));
    await tester.pumpAndSettle();

    verify(() => repo.saveDraft(any())).called(1);
  });

  testWidgets('taking a camera photo remembers which draft it belongs to', (
    tester,
  ) async {
    await pump(tester, ValueNotifier(7));

    await tester.tap(find.text(en.takePicture));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.camera));
    await tester.pumpAndSettle();

    verify(() => settings.setPendingPhotoTarget(7)).called(1);
    verify(() => images.pick(ImageSource.camera)).called(1);
  });

  testWidgets(
    'a form for the open activity is not reloaded when it is shown again',
    (tester) async {
      final form = ActivityFormCubit(repo, sensors, images);
      final workspace = ActivityWorkspaceCubit()..selectActivity(7);
      addTearDown(form.close);
      addTearDown(workspace.close);
      await form.load(7);
      clearInteractions(repo);

      await pump(tester, ValueNotifier(7), form: form, workspace: workspace);

      verifyNever(() => repo.getById(any()));
      expect(find.text('DH-001'), findsOneWidget);
    },
  );

  testWidgets('switching the form to a new activity tells the workspace', (
    tester,
  ) async {
    final form = ActivityFormCubit(repo, sensors, images);
    final workspace = ActivityWorkspaceCubit();
    addTearDown(form.close);
    addTearDown(workspace.close);
    final id = ValueNotifier<int?>(7);
    await pump(tester, id, form: form, workspace: workspace);
    expect(workspace.state.selectedId, 7);

    id.value = null;
    await tester.pumpAndSettle();

    expect(workspace.state.creatingNew, isTrue);
    expect(workspace.state.selectedId, isNull);
  });
}
