import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

// Round 4 form rules: B7 saved time on the right, B9 Simpan draf above Kirim
// (not in the app bar), B12 scroll-down arrow 56 dp and 24 dp up, B13 shortcut
// row, B15 Kirim truly disabled until 6 of 6 data are filled.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);
  final accel = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.04,
    capturedAt: now,
  );
  final gyro = SensorReadingModel(
    x: 0.001,
    y: 0.002,
    z: 0.003,
    stdDev: 0.01,
    capturedAt: now,
  );

  final fullDraft = DrillingActivityModel(
    id: 7,
    uuid: 'uuid-7',
    holeId: 'DH-107',
    activityDate: today,
    workStatus: WorkStatus.complete,
    photoPath: '/nonexistent/round4-photo.jpg',
    accelerometer: accel,
    gyroscope: gyro,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(today);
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
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.latestHoleId()).thenAnswer((_) async => 'DH-107');
    when(() => repo.getById(7)).thenAnswer((_) async => DataSuccess(fullDraft));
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
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
  });

  Future<void> pumpForm(
    WidgetTester tester, {
    int? id,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: id == null ? '/activity/new' : '/activity/$id/edit',
      routes: [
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

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  Finder buttonWithText(String text) => find.ancestor(
    of: find.text(text),
    matching: find.bySubtype<ButtonStyleButton>(),
  );

  testWidgets('Kirim is truly disabled while fewer than 6 data are filled', (
    tester,
  ) async {
    await pumpForm(tester);

    final submit = tester.widget<ButtonStyleButton>(buttonWithText('Kirim'));
    expect(submit.onPressed, isNull);
    expect(find.text('Wajib diisi'), findsNothing);
    // Round 5 item 20d: the "Lengkapi N data lagi" caption is gone.
    expect(find.text('Lengkapi 5 data lagi untuk mengirim'), findsNothing);
  });

  testWidgets('tapping the caption focuses the first missing field', (
    tester,
  ) async {
    await pumpForm(tester);

    final caption = find.bySemanticsLabel('Ke data yang belum lengkap');
    await tester.ensureVisible(caption);
    await tester.pumpAndSettle();
    await tester.tap(caption);
    await tester.pumpAndSettle();

    final field = tester.widget<EditableText>(
      find.descendant(
        of: find.byType(HoleIdFieldWidget),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.focusNode.hasFocus, isTrue);
  });

  testWidgets('Kirim is enabled when all 6 required data are filled', (
    tester,
  ) async {
    await pumpForm(tester, id: 7);

    final submit = tester.widget<ButtonStyleButton>(buttonWithText('Kirim'));
    expect(submit.onPressed, isNotNull);
    expect(find.textContaining('Lengkapi'), findsNothing);
  });

  testWidgets('Simpan draf is a secondary button above Kirim, not in app bar', (
    tester,
  ) async {
    await pumpForm(tester, id: 7);

    final saveDraft = buttonWithText('Simpan draf');
    expect(saveDraft, findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: saveDraft),
      findsNothing,
    );
    final saveTop = tester.getTopLeft(saveDraft).dy;
    final submitTop = tester.getTopLeft(buttonWithText('Kirim')).dy;
    final lastCardTop = tester.getTopLeft(find.text('STATUS')).dy;
    expect(saveTop, greaterThan(lastCardTop));
    expect(saveTop, lessThan(submitTop));
  });

  testWidgets('saved time is right-aligned on the progress row', (
    tester,
  ) async {
    await pumpForm(tester, id: 7);

    await tester.enterText(holeIdInput(), 'DH-109');
    await tester.pump(AppLimits.autosaveDebounce);
    await tester.pumpAndSettle();

    final saved = find.textContaining('Tersimpan');
    expect(saved, findsOneWidget);
    final text = tester.widget<Text>(saved);
    expect(text.textAlign, anyOf(TextAlign.right, TextAlign.end));
    expect(
      tester.getCenter(saved).dx,
      greaterThan(tester.getCenter(find.textContaining('lengkap')).dx),
    );
  });

  testWidgets('scroll-down arrow is 56 dp and sits 24 dp above the bottom', (
    tester,
  ) async {
    await pumpForm(tester);

    final arrow = find.bySemanticsLabel('Gulir ke bawah');
    expect(arrow, findsOneWidget);
    expect(tester.getSize(arrow), const Size(56, 56));
    final bottomGap = 844 - tester.getRect(arrow).bottom;
    expect(bottomGap, inInclusiveRange(24, 28));
  });

  testWidgets('shortcut row offers Gunakan DH-108 and fills the field', (
    tester,
  ) async {
    await pumpForm(tester);

    expect(find.text('Saran dari data terakhir'), findsOneWidget);
    expect(find.text('Gunakan DH-108'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Gunakan saran Hole ID DH-108'),
      findsOneWidget,
    );

    await tester.tap(find.text('Gunakan DH-108'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byType(HoleIdFieldWidget),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      'DH-108',
    );
    expect(find.text('Gunakan DH-108'), findsNothing);
  });
}
