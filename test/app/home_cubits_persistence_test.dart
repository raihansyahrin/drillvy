import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:drillvy/app/bootstrap.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/widgets/app_skeleton.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

class _Deps {
  _Deps(this.tempRoot) {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsService(SharedPreferencesAsync());
    picker = _MockImagePicker();
    when(picker.retrieveLostData).thenAnswer((_) async => LostDataResponse());
    sensors = SensorService(
      accelerometer: () => const Stream.empty(),
      gyroscope: () => const Stream.empty(),
    );
    images = ImageService(
      picker: picker,
      compress: (_, {required int maxSide, required int quality}) async =>
          Uint8List(1000),
      permission: (
        status: () async => PermissionStatus.granted,
        request: () async => PermissionStatus.granted,
        openSettings: () async => true,
      ),
      photosDir: () async => Directory('${tempRoot.path}/photos').create(),
    );
  }

  final Directory tempRoot;
  late final AppDatabase db;
  late final SettingsService settings;
  late final _MockImagePicker picker;
  late final SensorService sensors;
  late final ImageService images;
}

void main() {
  late Directory tempRoot;
  late _Deps deps;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    tempRoot = await Directory.systemTemp.createTemp('home_cubits_test_');
    deps = _Deps(tempRoot);
  });

  tearDown(() async {
    await deps.db.close();
    if (tempRoot.existsSync()) await tempRoot.delete(recursive: true);
  });

  testWidgets(
    'shows skeleton on first launch, then keeps list and filter across settings navigation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.runAsync(() async {
        final repo = DrillingRepository(deps.db);
        await repo.saveDraft(
          ActivityDraftModel(
            holeId: 'DH-101',
            activityDate: DateTime(2026, 12, 8),
            workStatus: WorkStatus.complete,
          ),
        );
        await repo.saveDraft(
          ActivityDraftModel(
            holeId: 'DH-102',
            activityDate: DateTime(2026, 12, 8),
            workStatus: WorkStatus.notComplete,
          ),
        );
      });

      final app = (await tester.runAsync(
        () => bootstrap(
          db: deps.db,
          settings: deps.settings,
          sensors: deps.sensors,
          images: deps.images,
        ),
      ))!;

      await tester.pumpWidget(app);

      // Very first launch shows skeleton while loading.
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(AppSkeleton), findsWidgets);

      // Wait for Drift's async stream to emit the seeded records.
      for (var i = 0; i < 40; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
        if (find.byType(AppSkeleton).evaluate().isEmpty) break;
      }
      expect(find.byType(AppSkeleton), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('DH-101'), findsOneWidget);
      expect(find.text('DH-102'), findsOneWidget);

      // Set status filter to Complete.
      final l10n = AppLocalizations.of(tester.element(find.byType(HomePage)));
      await tester.tap(find.bySemanticsLabel(l10n.filterButtonLabel));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(find.text(l10n.statusComplete).last);
      await tester.pump();
      await tester.tap(find.text(l10n.filterApply));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('DH-101'), findsOneWidget);
      expect(find.text('DH-102'), findsNothing);

      // Navigate to /settings, then back to /.
      final router = GoRouter.of(tester.element(find.byType(HomePage)));
      router.go('/settings');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);

      GoRouter.of(tester.element(find.byType(SettingsPage))).go('/');
      await tester.pump();

      // First frame after returning: no skeleton, same filtered cards, filter active.
      expect(find.byType(SettingsPage), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(AppSkeleton), findsNothing);
      expect(find.text('DH-101'), findsOneWidget);
      expect(find.text('DH-102'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
