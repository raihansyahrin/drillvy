import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 20, adapted by R7-8: the progress segments are gone. A
// "Belum: ..." summary sits above Save draft / Submit, lists the unfilled
// cards and is hidden when all are filled. No "Lengkapi N data lagi".

class _MockRepo extends Mock implements DrillingRepository {}

class _MockSensors extends Mock implements SensorService {}

class _MockImages extends Mock implements ImageService {}

class _MockSettings extends Mock implements SettingsService {}

SensorReadingModel _reading() => SensorReadingModel(
  x: 0.1,
  y: 0.2,
  z: 9.8,
  stdDev: 0.01,
  capturedAt: DateTime(2026, 12, 9),
);

DrillingActivityModel _activity({String holeId = 'DH-1', bool full = false}) {
  final now = DateTime(2026, 12, 9);
  return DrillingActivityModel(
    id: 5,
    uuid: 'u5',
    holeId: holeId,
    activityDate: now,
    workStatus: full ? WorkStatus.complete : null,
    photoPath: full ? '/nonexistent/p.jpg' : null,
    accelerometer: full ? _reading() : null,
    gyroscope: full ? _reading() : null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );
}

void main() {
  late _MockRepo repo;
  final sensors = _MockSensors();

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
  });

  setUp(() {
    repo = _MockRepo();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => repo.latestHoleId()).thenAnswer((_) async => null);
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(_reading());
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
  });

  Future<void> pump(
    WidgetTester tester,
    DrillingActivityModel activity, {
    Size size = const Size(390, 600),
  }) async {
    when(() => repo.getById(5)).thenAnswer((_) async => DataSuccess(activity));
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: _MockImages()),
          RepositoryProvider<SettingsService>.value(value: _MockSettings()),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const ActivityFormPage(id: 5),
              ),
            ],
          ),
          locale: const Locale('id'),
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the missing line lists the missing cards in card order', (
    tester,
  ) async {
    await pump(tester, _activity());
    expect(
      find.text('Belum: Akselerometer, Giroskop, Foto, Status'),
      findsOneWidget,
    );
  });

  testWidgets('everything filled hides the summary', (tester) async {
    await pump(tester, _activity(full: true));
    expect(find.byKey(const ValueKey('progress-missing-line')), findsNothing);
    expect(find.text('Semua terisi'), findsNothing);
  });

  testWidgets('no "Lengkapi ... data lagi" caption exists', (tester) async {
    await pump(tester, _activity());
    expect(find.textContaining('Lengkapi'), findsNothing);
  });

  testWidgets('tapping the summary brings the first missing card on screen', (
    tester,
  ) async {
    await pump(tester, _activity());
    await tester.tap(find.byKey(const ValueKey('progress-missing-line')));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(SensorCaptureWidget).first);
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.top, lessThan(600));
  });

  testWidgets('the summary scrolls with the content (no sticky header)', (
    tester,
  ) async {
    await pump(tester, _activity());
    final line = find.byKey(const ValueKey('progress-missing-line'));
    final before = tester.getTopLeft(line).dy;
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(line).dy, lessThan(before));
  });

  testWidgets('works at 320 dp and text scale 2.0 without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pump(tester, _activity(), size: const Size(320, 640));
    expect(tester.takeException(), isNull);
  });
}
