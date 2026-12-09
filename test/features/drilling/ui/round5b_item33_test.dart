import 'dart:io';

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5b item 33: detail AppBar icons + destructive token, icon size audit,
// and X/Y/Z letter-to-value spacing.

class _MockRepo extends Mock implements DrillingRepository {}

class _MockSensors extends Mock implements SensorService {}

class _MockImages extends Mock implements ImageService {}

class _MockSettings extends Mock implements SettingsService {}

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  late _MockRepo repo;

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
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
  });

  testWidgets('draft detail AppBar actions: 12 dp right inset, 40 dp boxes, '
      'destructive red and textPrimary colours', (tester) async {
    final now = DateTime(2026, 12, 9);
    when(() => repo.getById(1)).thenAnswer(
      (_) async => DataSuccess(
        DrillingActivityModel(
          id: 1,
          uuid: 'u1',
          holeId: 'DH-1',
          activityDate: now,
          workStatus: WorkStatus.complete,
          photoPath: null,
          accelerometer: null,
          gyroscope: null,
          recordStatus: RecordStatus.draft,
          createdAt: now,
          updatedAt: now,
          submittedAt: null,
        ),
      ),
    );

    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: _MockSensors()),
          RepositoryProvider<ImageService>.value(value: _MockImages()),
          RepositoryProvider<SettingsService>.value(value: _MockSettings()),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/activity/1',
            routes: [
              GoRoute(
                path: '/activity/1',
                builder: (_, _) => const ActivityFormPage(id: 1),
              ),
            ],
          ),
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final editBtn = find.bySemanticsLabel('Edit');
    final deleteBtn = find.bySemanticsLabel('Delete');
    expect(editBtn, findsOneWidget);
    expect(deleteBtn, findsOneWidget);

    final deleteRect = tester.getRect(deleteBtn);
    expect(360 - deleteRect.right, greaterThanOrEqualTo(12));
    expect(deleteRect.size, const Size(56, 56));

    final tokens = tester.element(deleteBtn).tokens;
    final editIcon = tester.widget<AppIcon>(
      find.descendant(of: editBtn, matching: find.byType(AppIcon)),
    );
    final deleteIcon = tester.widget<AppIcon>(
      find.descendant(of: deleteBtn, matching: find.byType(AppIcon)),
    );
    expect(editIcon.color, tokens.textPrimary);
    expect(deleteIcon.color, tokens.destructive);

    // 40 dp rounded box inside each action.
    for (final btn in [editBtn, deleteBtn]) {
      final box = find.descendant(
        of: btn,
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == tokens.fieldFill,
        ),
      );
      expect(box, findsOneWidget);
      expect(tester.getSize(box), const Size(40, 40));
    }
  });

  test(
    'destructive token meets 4.5:1 contrast on fieldFill in both themes',
    () {
      for (final tokens in [AppTokens.light, AppTokens.dark]) {
        expect(
          _contrastRatio(tokens.destructive, tokens.fieldFill),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrastRatio(tokens.textPrimary, tokens.fieldFill),
          greaterThanOrEqualTo(4.5),
        );
      }
    },
  );

  testWidgets('nav bar icons use icon24 whether selected or not', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          bottomNavigationBar: AppNavBar(current: AppNavDestination.home),
        ),
      ),
    );
    final icons = tester.widgetList<AppIcon>(find.byType(AppIcon));
    expect(icons, isNotEmpty);
    for (final icon in icons) {
      expect(icon.size, AppTokens.icon24);
    }
  });

  test('guard: every AppIcon( in lib uses an AppTokens.icon* constant', () {
    final callRe = RegExp(r'AppIcon\s*\(([\s\S]*?)\)', multiLine: true);
    final sizeRe = RegExp(r'\bsize\s*:\s*([^,\)]+)');
    final tokenRe = RegExp(r'^AppTokens\.icon\d+$');
    final violations = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final content = entity.readAsStringSync();
      for (final m in callRe.allMatches(content)) {
        final args = m.group(1)!;
        final sizeMatch = sizeRe.firstMatch(args);
        if (sizeMatch == null) {
          // Default size on AppIcon constructor is allowed only in app_icon.dart
          if (!entity.path.endsWith('app_icon.dart')) {
            violations.add('${entity.path}: missing size: (${m.group(0)})');
          }
          continue;
        }
        final expr = sizeMatch.group(1)!.trim();
        if (!tokenRe.hasMatch(expr) && expr != 'size') {
          violations.add('${entity.path}: raw size "$expr"');
        }
      }
    }
    expect(violations, isEmpty);
  });

  testWidgets('X/Y/Z axis letter has >= 12 dp gap before its value and values '
      'align at the same x', (tester) async {
    final reading = SensorReadingModel(
      x: 0.124,
      y: 0.512,
      z: 9.801,
      stdDev: 0.01,
      capturedAt: DateTime(2026, 12, 9),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SensorAxesWidget(unit: 'm/s²', reading: reading),
        ),
      ),
    );

    final xs = <double>[];
    for (final (axis, val) in [
      ('X', '0.124'),
      ('Y', '0.512'),
      ('Z', '9.801'),
    ]) {
      final letterBox = find.ancestor(
        of: find.text(axis),
        matching: find.byType(SizedBox),
      );
      final letterRight = tester.getRect(letterBox.first).right;
      final valueLeft = tester.getRect(find.text(val)).left;
      expect(
        valueLeft - letterRight,
        greaterThanOrEqualTo(12),
        reason: '$axis gap',
      );
      xs.add(valueLeft);
    }
    expect(xs[0], closeTo(xs[1], 0.5));
    expect(xs[0], closeTo(xs[2], 0.5));
  });
}
