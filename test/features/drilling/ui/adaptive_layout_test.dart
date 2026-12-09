import 'dart:io';
import 'dart:async';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_workspace_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_list_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/constrained_body_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late AppDatabase db;
  late _MockSensorService sensors;
  late _MockImageService images;

  const compact = Size(390, 844);
  const landscape = Size(844, 390);
  const tablet = Size(1280, 800);
  const medium = Size(700, 1000);

  final en = lookupAppLocalizations(const Locale('en'));
  final reading = SensorReadingModel(
    x: 0.1,
    y: 9.8,
    z: 0.15,
    stdDev: 0.02,
    capturedAt: DateTime(2026, 12, 8, 10),
  );

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = AppDatabase(NativeDatabase.memory());
    sensors = _MockSensorService();
    images = _MockImageService();
    when(() => images.photosDir).thenReturn(
      () async => Directory.systemTemp.createTemp('adaptive_photos_'),
    );

    when(
      () => images.recoverLostPhoto(),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => images.deleteOrphans(any(), minAge: any(named: 'minAge')),
    ).thenAnswer((_) async {});
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn((pitchDeg: 0.0, rollDeg: 0.0));
  });

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(Duration.zero);
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(reading);
  });

  Future<void> resize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required Size size,
    List<String> seededHoleIds = const [],
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final app = await tester.runAsync(() async {
      final repo = DrillingRepository(db);
      for (final holeId in seededHoleIds) {
        await repo.saveDraft(
          ActivityDraftModel(holeId: holeId, activityDate: DateTime(2026, 12)),
        );
      }
      final settings = SettingsService(SharedPreferencesAsync());
      await settings.markLanguageChosen();
      return bootstrap(
        db: db,
        settings: settings,
        sensors: sensors,
        images: images,
      );
    });
    await tester.pumpWidget(app!);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
  }

  Future<void> closeApp(WidgetTester tester) async {
    // Let a pending autosave write finish in real time before closing.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }

  int selectedTab(WidgetTester tester) {
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    final controller =
        tabBar.controller ??
        DefaultTabController.of(tester.element(find.byType(TabBar)));
    return controller.index;
  }

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  Finder buttonWithText(String text) => find.ancestor(
    of: find.text(text),
    matching: find.bySubtype<ButtonStyleButton>(),
  );

  testWidgets('expanded width shows the list and the form side by side', (
    tester,
  ) async {
    await pumpApp(tester, size: tablet, seededHoleIds: ['DH-LIST']);

    await tester.tap(find.text('DH-LIST'));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityWorkspacePage), findsOneWidget);
    expect(find.byType(ActivityListWidget), findsWidgets);
    expect(find.byType(ActivityFormPage), findsOneWidget);
    final listRight = tester
        .getTopRight(find.byType(ActivityListWidget).first)
        .dx;
    final formLeft = tester.getTopLeft(find.byType(ActivityFormPage)).dx;
    expect(listRight, lessThanOrEqualTo(formLeft));

    await closeApp(tester);
  });

  testWidgets('medium width limits the form to 600 dp', (tester) async {
    await pumpApp(tester, size: medium);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.byType(ConstrainedBodyWidget), findsOneWidget);
    final fieldBox = find.byType(HoleIdFieldWidget);
    expect(tester.getSize(fieldBox).width, lessThanOrEqualTo(600));
    expect(tester.getCenter(fieldBox).dx, closeTo(medium.width / 2, 1));
    expect(find.byType(ActivityWorkspacePage), findsNothing);

    await closeApp(tester);
  });

  testWidgets('rotating keeps the hole id and the selected tab', (
    tester,
  ) async {
    await pumpApp(tester, size: compact);

    await tester.tap(find.text(en.tabOnline));
    await tester.pumpAndSettle();
    expect(selectedTab(tester), equals(1));

    await resize(tester, landscape);
    await tester.pumpAndSettle();
    expect(selectedTab(tester), equals(1));

    await resize(tester, compact);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(holeIdInput(), 'DH-ROTATE');
    await tester.pump();

    await resize(tester, landscape);
    await tester.pumpAndSettle();
    expect(find.text('DH-ROTATE'), findsOneWidget);
    // Phone landscape is one pane now, so the open form hides the home tab bar.
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await resize(tester, compact);
    await tester.pumpAndSettle();
    expect(find.text('DH-ROTATE'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await closeApp(tester);
  });

  testWidgets('a pending sensor capture completes after rotation and folding', (
    tester,
  ) async {
    final capture = Completer<DataState<SensorReadingModel>>();
    when(
      () => sensors.capture(SensorType.accelerometer),
    ).thenAnswer((_) => capture.future);
    await pumpApp(tester, size: compact);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text(en.accelerometer),
          matching: find.byType(SensorCaptureWidget),
        ),
        matching: buttonWithText(en.captureData),
      ),
    );
    await tester.pump();

    await resize(tester, landscape);
    await resize(tester, tablet);
    expect(find.byType(ActivityWorkspacePage), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsOneWidget);

    capture.complete(DataSuccess(reading));
    await tester.pumpAndSettle();

    verify(() => sensors.capture(SensorType.accelerometer)).called(1);
    expect(find.text('0.100'), findsOneWidget);
    expect(find.text('9.800'), findsOneWidget);
    expect(find.text('0.150'), findsOneWidget);
    expect(find.textContaining('m/s²'), findsOneWidget);

    await closeApp(tester);
  });

  testWidgets(
    'shrinking from expanded to compact keeps the selected activity open',
    (tester) async {
      await pumpApp(tester, size: tablet, seededHoleIds: ['DH-SELECT']);

      await tester.tap(find.text('DH-SELECT'));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityWorkspacePage), findsOneWidget);

      await resize(tester, compact);
      await tester.pumpAndSettle();

      expect(find.byType(ActivityWorkspacePage), findsNothing);
      expect(find.byType(ActivityFormPage), findsOneWidget);
      expect(find.text('DH-SELECT'), findsOneWidget);

      await closeApp(tester);
    },
  );
}
