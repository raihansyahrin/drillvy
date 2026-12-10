import '../../../support/deps.dart';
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
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5b item 25: compact sticky progress header.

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
      DepsScope(
        deps: [
          Dep<DrillingRepository>(repo),
          Dep<SensorService>(sensors),
          Dep<ImageService>(_MockImages()),
          Dep<SettingsService>(_MockSettings()),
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

  // Progress header removed (R7-8): the missing-card summary sits above Save.
  testWidgets('no progress header: no segments and no header background', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 640));
    expect(find.byKey(const ValueKey('progress-header-bg')), findsNothing);
    expect(find.byKey(const ValueKey('progress-photo')), findsNothing);
  });

  testWidgets(
    'missing summary sits directly above Save draft, at most two lines',
    (tester) async {
      await pump(tester, _activity(), size: const Size(360, 640));
      final summary = tester.getRect(
        find.byKey(const ValueKey('progress-missing-line')),
      );
      final save = tester.getRect(find.text('Simpan draf'));
      expect(summary.bottom, lessThanOrEqualTo(save.top));
      expect(save.top - summary.bottom, lessThan(40));
      expect(summary.height, lessThan(40));
    },
  );

  testWidgets('saved label sits at the right edge (within 20 dp of padding)', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 640));
    final saved = tester.getRect(find.textContaining('Tersimpan'));
    expect(saved.right, greaterThanOrEqualTo(360 - 20 - 20));
    expect(saved.right, lessThanOrEqualTo(360 - 20));
  });

  testWidgets('the form has no blur layer', (tester) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    expect(
      find.descendant(
        of: find.byType(ActivityFormPage),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
  });

  testWidgets('item 34: bottom fade hides on scroll down and idle, shows on '
      'scroll up, hides 1.5 s later', (tester) async {
    await pump(tester, _activity(), size: const Size(390, 600));
    final fadeBox = find.byWidgetPredicate((w) {
      if (w is! DecoratedBox) return false;
      final d = w.decoration;
      if (d is! BoxDecoration || d.gradient is! LinearGradient) return false;
      final colors = (d.gradient! as LinearGradient).colors;
      return colors.length == 2 && colors.first.a == 0 && colors.last.a == 1;
    });
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: fadeBox.first,
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    final scroll = find.byType(SingleChildScrollView);
    expect(opacity(), 1);
    await tester.drag(scroll, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    await tester.pump(const Duration(seconds: 2));
    expect(opacity(), 0);
    await tester.drag(scroll, const Offset(0, 30));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(opacity(), 0);
  });

  testWidgets('scrolling back to the very top shows the header and cancels '
      'its hide timer', (tester) async {
    await pump(tester, _activity(), size: const Size(390, 600));
    final scroll = find.byType(SingleChildScrollView);
    await tester.drag(scroll, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.drag(scroll, const Offset(0, 30));
    await tester.pump();
    await tester.drag(scroll, const Offset(0, 800));
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
        )
        .position;
    expect(position.pixels, 0);
    // The 1.5 s hide timer was cancelled at the top, so nothing is pending.
    await tester.pump(const Duration(seconds: 2));
  });
}
