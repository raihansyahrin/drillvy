import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 2: system back and swipe back must show the same discard
// dialog as the X button. Law: dirty form asks, with or without Hole ID;
// a clean or read-only form closes at once without a dialog.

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

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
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
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(1));
    when(() => settings.setPendingPhotoTarget(any())).thenAnswer((_) async {});
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  Future<GoRouter> pumpFormPushed(WidgetTester tester, {int? id}) async {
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
          RepositoryProvider<DrillingRepository>.value(value: repo),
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
    return router;
  }

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  testWidgets('system back with a Hole ID asks to discard instead of saving', (
    tester,
  ) async {
    await pumpFormPushed(tester);

    await tester.enterText(holeIdInput(), 'DH-BACK');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DiscardDialogWidget), findsOneWidget);
    expect(find.text(en.discardTitle), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsOneWidget);
    verifyNever(() => repo.saveDraft(any()));

    await tester.tap(find.text(en.keepEditing));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  testWidgets('system back with a dirty form and no Hole ID asks to discard', (
    tester,
  ) async {
    await pumpFormPushed(tester);

    await tester.enterText(holeIdInput(), 'DH');
    await tester.pump();
    await tester.enterText(holeIdInput(), '');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DiscardDialogWidget), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsOneWidget);
  });

  testWidgets('system back on a clean new form closes without a dialog', (
    tester,
  ) async {
    await pumpFormPushed(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DiscardDialogWidget), findsNothing);
    expect(find.byType(ActivityFormPage), findsNothing);
    expect(find.text('home route'), findsOneWidget);
  });

  testWidgets(
    'system back on a read-only submitted form closes without a dialog',
    (tester) async {
      final now = DateTime(2026, 12, 8, 10, 30);
      when(() => repo.getById(7)).thenAnswer(
        (_) async => DataSuccess(
          DrillingActivityModel(
            id: 7,
            uuid: 'uuid-7',
            holeId: 'DH-SENT',
            activityDate: DateTime(2026, 12, 8),
            workStatus: WorkStatus.complete,
            photoPath: null,
            accelerometer: null,
            gyroscope: null,
            recordStatus: RecordStatus.submitted,
            createdAt: now,
            updatedAt: now,
            submittedAt: now,
          ),
        ),
      );
      await pumpFormPushed(tester, id: 7);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(DiscardDialogWidget), findsNothing);
      expect(find.byType(ActivityFormPage), findsNothing);
    },
  );
}
