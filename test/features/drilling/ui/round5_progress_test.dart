import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 20: segment i = card i, hollow = missing, tappable, a
// "Belum: ..." line, sticky under the AppBar, no "Lengkapi N data lagi".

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
  final tokens = AppTokens.dark;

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

  Color segmentColor(WidgetTester tester, String name) {
    final box = find.descendant(
      of: find.byKey(ValueKey('progress-$name')),
      matching: find.byType(DecoratedBox),
    );
    final deco = tester.widget<DecoratedBox>(box.first).decoration;
    return (deco as BoxDecoration).color!;
  }

  const order = [
    'activityDate',
    'holeId',
    'accelerometer',
    'gyroscope',
    'photo',
    'workStatus',
  ];

  testWidgets('date + Hole ID filled: segments 1-2 orange, 3-6 hollow', (
    tester,
  ) async {
    await pump(tester, _activity());
    final colors = [for (final n in order) segmentColor(tester, n)];
    expect(colors.sublist(0, 2), everyElement(tokens.primary));
    expect(colors.sublist(2), everyElement(tokens.hairline));
  });

  testWidgets('only Hole ID empty: only segment 2 is hollow', (tester) async {
    await pump(tester, _activity(holeId: '', full: true));
    final hollow = [
      for (final n in order)
        if (segmentColor(tester, n) == tokens.hairline) n,
    ];
    expect(hollow, ['holeId']);
  });

  testWidgets('the missing line lists the missing cards in card order', (
    tester,
  ) async {
    await pump(tester, _activity());
    expect(
      find.text('Belum: Akselerometer, Giroskop, Foto, Status'),
      findsOneWidget,
    );
  });

  testWidgets('everything filled shows "Semua terisi"', (tester) async {
    await pump(tester, _activity(full: true));
    expect(find.text('Semua terisi'), findsOneWidget);
  });

  testWidgets('no "Lengkapi ... data lagi" caption exists', (tester) async {
    await pump(tester, _activity());
    expect(find.textContaining('Lengkapi'), findsNothing);
  });

  testWidgets('tapping segment 5 brings the photo card on screen', (
    tester,
  ) async {
    await pump(tester, _activity());
    await tester.tap(find.byKey(const ValueKey('progress-photo')));
    await tester.pumpAndSettle();
    final rect = tester.getRect(find.byType(PhotoPickerWidget));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.top, lessThan(600));
  });

  testWidgets('segments are at least 48 dp high', (tester) async {
    await pump(tester, _activity());
    for (final n in order) {
      expect(
        tester.getSize(find.byKey(ValueKey('progress-$n'))).height,
        greaterThanOrEqualTo(48),
      );
    }
  });

  testWidgets('the header hides (slides off) after scrolling down 500 px', (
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
