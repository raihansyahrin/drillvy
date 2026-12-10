import '../support/deps.dart';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

// Law: on a phone, system back (Android gesture or button, iOS edge swipe)
// goes one page up. Home -> Detail -> Edit comes back as Edit -> Detail
// (read-only) -> Home. It never leaves the app early and never shows a
// stale editable form behind the page.
void main() {
  late AppDatabase db;
  late _MockImageService images;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    db = AppDatabase(NativeDatabase.memory());
    images = _MockImageService();
    when(() => images.photosDir).thenReturn(
      () async => Directory.systemTemp.createTemp('back_navigation_'),
    );
    when(
      () => images.recoverLostPhoto(),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => images.deleteOrphans(any(), minAge: any(named: 'minAge')),
    ).thenAnswer((_) async {});
    when(() => images.delete(any())).thenAnswer((_) async {});
  });

  setUpAll(() {
    registerFallbackValue(<String>{});
    registerFallbackValue(Duration.zero);
  });

  Future<void> pumpPhone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await tester.runAsync(() async {
      await DrillingRepository(db).saveDraft(
        ActivityDraftModel(holeId: 'DH-BACK', activityDate: DateTime(2026, 12)),
      );
      final settings = SettingsService(SharedPreferencesAsync());
      await settings.markLanguageChosen();
      return bootstrap(
        db: db,
        settings: settings,
        sensors: _MockSensorService(),
        images: images,
      );
    });
    await tester.pumpWidget(app!);
    await tester.pumpAndSettle();
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(db.close);
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Home -> Detail -> Edit: system back returns one page at a time',
    (tester) async {
      await pumpPhone(tester);
      await tester.tap(find.text('DH-BACK'));
      await tester.pumpAndSettle();
      expect(find.byType(ActivityFormPage), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);

      // Edit -> Detail, and the detail is read-only again.
      await systemBack(tester);
      expect(find.byType(ActivityFormPage), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      // Detail -> Home.
      await systemBack(tester);
      expect(find.byType(ActivityFormPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('DH-BACK'), findsOneWidget);

      await closeApp(tester);
    },
  );

  testWidgets('Home -> New form: system back returns to Home', (tester) async {
    await pumpPhone(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.byType(ActivityFormPage), findsOneWidget);

    await systemBack(tester);
    expect(find.byType(HomePage), findsOneWidget);

    await closeApp(tester);
  });
}
