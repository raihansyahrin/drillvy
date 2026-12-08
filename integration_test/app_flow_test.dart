import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/form_actions_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:integration_test/integration_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _FakeImagePicker extends Fake implements ImagePicker {
  _FakeImagePicker(this._tempRoot);

  final Directory _tempRoot;
  int _pickCount = 0;

  @override
  Future<LostDataResponse> retrieveLostData() async => LostDataResponse();

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    final assetData = await rootBundle.load('assets/sample/core_1.jpg');
    final bytes = assetData.buffer.asUint8List(
      assetData.offsetInBytes,
      assetData.lengthInBytes,
    );
    _pickCount += 1;
    final sourceFile = File('${_tempRoot.path}/picked_$_pickCount.jpg');
    await sourceFile.writeAsBytes(bytes, flush: true);
    return XFile(sourceFile.path);
  }
}

class _FlowHarness {
  _FlowHarness(this.tempRoot)
    : dbFile = File('${tempRoot.path}/drillvy.sqlite'),
      photosDir = Directory('${tempRoot.path}/photos') {
    sensors = SensorService(
      accelerometer: () => Stream.fromIterable(const [
        (x: 0.100, y: 9.800, z: 0.150),
        (x: 0.100, y: 9.800, z: 0.150),
      ]),
      gyroscope: () => Stream.fromIterable(const [
        (x: 0.001, y: 0.002, z: 0.003),
        (x: 0.001, y: 0.002, z: 0.003),
      ]),
    );
    images = ImageService(
      picker: _FakeImagePicker(tempRoot),
      compress: (sourcePath, {required int maxSide, required int quality}) =>
          File(sourcePath).readAsBytes(),
      permission: (
        status: () async => PermissionStatus.granted,
        request: () async => PermissionStatus.granted,
        openSettings: () async => true,
      ),
      photosDir: () async => photosDir.create(recursive: true),
    );
  }

  final Directory tempRoot;
  final File dbFile;
  final Directory photosDir;
  late final SensorService sensors;
  late final ImageService images;
  AppDatabase? activeDb;

  Future<Widget> launch() {
    final db = AppDatabase(NativeDatabase(dbFile));
    activeDb = db;
    return bootstrap(
      db: db,
      settings: SettingsService(SharedPreferencesAsync()),
      sensors: sensors,
      images: images,
    );
  }

  Future<void> closeActiveDb(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final db = activeDb;
    activeDb = null;
    if (db != null) {
      await db.close();
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;
  late _FlowHarness harness;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    tempRoot = await Directory.systemTemp.createTemp('app_flow_test_');
    harness = _FlowHarness(tempRoot);
  });

  tearDown(() async {
    final db = harness.activeDb;
    harness.activeDb = null;
    if (db != null) {
      await db.close();
    }
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  Finder holeIdInput() => find.descendant(
    of: find.byType(HoleIdFieldWidget),
    matching: find.byType(TextField),
  );

  Finder formButtonWithText(String label) => find.descendant(
    of: find.byType(ActivityFormPage),
    matching: find.ancestor(
      of: find.text(label),
      matching: find.bySubtype<ButtonStyleButton>(),
    ),
  );

  Finder actionButtonWithText(String label) => find.descendant(
    of: find.byType(FormActionsWidget),
    matching: find.ancestor(
      of: find.text(label),
      matching: find.bySubtype<ButtonStyleButton>(),
    ),
  );

  Finder cardForHoleId(String holeId) => find.ancestor(
    of: find.text(holeId),
    matching: find.byType(ActivityCardWidget),
  );

  Future<void> revealAndTap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      final formScrollable = find.descendant(
        of: find.byType(ActivityFormPage),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: formScrollable.evaluate().isNotEmpty
            ? formScrollable.first
            : find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
  }

  Future<void> selectTab(WidgetTester tester, String tabLabel) async {
    await tester.tap(
      find.descendant(of: find.byType(TabBar), matching: find.text(tabLabel)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  Future<void> launchApp(WidgetTester tester) async {
    final app = await harness.launch();
    await tester.pumpWidget(app);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(TabBar),
        matching: find.text(l10n(tester).tabOffline),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(TabBar),
        matching: find.text(l10n(tester).tabOnline),
      ),
      findsOneWidget,
    );
  }

  testWidgets('field flow: draft, edit, submit, read-only', (tester) async {
    await launchApp(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await revealAndTap(tester, find.byType(DateFieldWidget));
    await tester.pumpAndSettle();
    final calendar = find.byType(CalendarDatePicker);
    expect(calendar, findsOneWidget);
    final today = DateUtils.dateOnly(DateTime.now());
    expect(
      DateUtils.dateOnly(tester.widget<CalendarDatePicker>(calendar).lastDate),
      equals(today),
    );
    final okLabel = MaterialLocalizations.of(
      tester.element(calendar),
    ).okButtonLabel;
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text(okLabel),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(HoleIdFieldWidget));
    await tester.pumpAndSettle();
    await tester.enterText(holeIdInput(), 'DH-001');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await revealAndTap(tester, formButtonWithText(l10n(tester).accelerometer));
    await tester.pump(
      AppLimits.sensorWindow + const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('x 0.100  y 9.800  z 0.150'), findsOneWidget);

    await revealAndTap(tester, formButtonWithText(l10n(tester).gyroscope));
    await tester.pump(
      AppLimits.sensorWindow + const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('x 0.001  y 0.002  z 0.003'), findsOneWidget);

    await revealAndTap(tester, formButtonWithText(l10n(tester).takePicture));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(l10n(tester).gallery),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final statusDropdown = find.descendant(
      of: find.byType(ActivityFormPage),
      matching: find.byType(DropdownButtonFormField<WorkStatus>),
    );
    await revealAndTap(tester, statusDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n(tester).statusComplete).last);
    await tester.pump(
      AppLimits.autosaveDebounce + const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();

    await revealAndTap(tester, actionButtonWithText(l10n(tester).saveAsDraft));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(cardForHoleId('DH-001'), findsOneWidget);

    await tester.tap(cardForHoleId('DH-001'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await revealAndTap(tester, actionButtonWithText(l10n(tester).submit));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    await selectTab(tester, l10n(tester).tabOnline);
    expect(cardForHoleId('DH-001'), findsOneWidget);

    await selectTab(tester, l10n(tester).tabOffline);
    expect(find.byType(ActivityCardWidget), findsNothing);
    expect(find.text(l10n(tester).emptyOffline), findsOneWidget);

    await selectTab(tester, l10n(tester).tabOnline);
    await tester.tap(cardForHoleId('DH-001'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityFormPage), findsOneWidget);
    expect(find.text(l10n(tester).readOnlySubmitted), findsOneWidget);

    await harness.closeActiveDb(tester);
  });

  testWidgets('autosaved draft survives an app restart', (tester) async {
    await launchApp(tester);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await tester.ensureVisible(find.byType(HoleIdFieldWidget));
    await tester.pumpAndSettle();
    await tester.enterText(holeIdInput(), 'DH-AUTO');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(
      AppLimits.autosaveDebounce + const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();

    await harness.closeActiveDb(tester);

    await launchApp(tester);
    expect(cardForHoleId('DH-AUTO'), findsOneWidget);

    await harness.closeActiveDb(tester);
  });
}
