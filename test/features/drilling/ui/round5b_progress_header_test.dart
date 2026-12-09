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
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  testWidgets('height <= 80 dp at 360 dp, one text row, no extra line', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 640));
    final bg = find.byKey(const ValueKey('progress-header-bg'));
    expect(tester.getSize(bg).height, lessThanOrEqualTo(80));
    // Row 1 holds the missing text: it sits above the segments, one line.
    final line = tester.getRect(
      find.byKey(const ValueKey('progress-missing-line')),
    );
    final seg = tester.getRect(find.byKey(const ValueKey('progress-photo')));
    expect(line.bottom, lessThanOrEqualTo(seg.top + 4));
    expect(find.textContaining('Tersimpan'), findsOneWidget);
  });

  testWidgets('saved label sits at the right edge (within 20 dp of padding)', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 640));
    final saved = tester.getRect(find.textContaining('Tersimpan'));
    expect(saved.right, greaterThanOrEqualTo(360 - 20 - 20));
    expect(saved.right, lessThanOrEqualTo(360 - 20));
  });

  testWidgets('background is transparent at offset 0, glass (no solid '
      'surface) once content scrolls under it', (tester) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    double glass() => tester
        .widget<AnimatedOpacity>(
          find.byKey(const ValueKey('progress-header-bg')),
        )
        .opacity;
    expect(glass(), 0);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    // Item 31: scrolling down hides the header, scrolling up shows it.
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 60));
    await tester.pumpAndSettle();
    expect(glass(), 1);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('progress-header-bg')),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
  });

  testWidgets('item 34: nothing behind the header is a more than 50% opaque '
      'colour', (tester) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 60));
    await tester.pumpAndSettle();
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byKey(const ValueKey('progress-header-bg')),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect(boxes, isNotEmpty);
    for (final b in boxes) {
      final c = (b.decoration as BoxDecoration).color;
      if (c != null) expect(c.a, lessThanOrEqualTo(0.5));
    }
  });

  testWidgets('segments keep a 48 dp hit area', (tester) async {
    await pump(tester, _activity(), size: const Size(360, 640));
    expect(
      tester.getSize(find.byKey(const ValueKey('progress-photo'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  // Item 31: hide on scroll down / idle, show on scroll up.
  bool headerShown(WidgetTester tester) =>
      tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset ==
      Offset.zero;

  testWidgets('item 31: header hides on scroll down, stays hidden idle, '
      'shows on scroll up, hides 1.5 s later, shows at the top', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    final scroll = find.byType(SingleChildScrollView);
    expect(headerShown(tester), isTrue);

    await tester.drag(scroll, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(headerShown(tester), isFalse);
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byType(AnimatedSlide),
                  matching: find.byType(IgnorePointer),
                )
                .first,
          )
          .ignoring,
      isTrue,
    );

    await tester.drag(scroll, const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isFalse);

    await tester.drag(scroll, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isTrue);
  });

  testWidgets('item 31: content does not move when the header hides', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    final before = tester.getTopLeft(find.byType(PhotoPickerWidget)).dy;
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -100),
    );
    await tester.pumpAndSettle();
    expect(headerShown(tester), isFalse);
    expect(
      tester.getTopLeft(find.byType(PhotoPickerWidget)).dy,
      closeTo(
        before -
            tester
                .state<ScrollableState>(find.byType(Scrollable).first)
                .position
                .pixels,
        0.5,
      ),
    );
  });

  testWidgets('item 31: disableAnimations flips the state without frames', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pump(tester, _activity(), size: const Size(360, 400));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pump();
    expect(headerShown(tester), isFalse);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 100));
    await tester.pump();
    expect(headerShown(tester), isTrue);
  });

  testWidgets('item 31: tapping a segment scrolls and shows the header', (
    tester,
  ) async {
    await pump(tester, _activity(), size: const Size(360, 400));
    await tester.tap(find.byKey(const ValueKey('progress-workStatus')));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();
    expect(headerShown(tester), isFalse);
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
}
