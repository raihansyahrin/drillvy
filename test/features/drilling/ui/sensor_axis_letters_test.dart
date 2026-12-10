import 'dart:math' as math;

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 4: axis letter sits on the same line as its value.
// Law: for each axis the letter and value share one vertical centre
// (within 2 px), and the Y letter is below the X value.

void main() {
  final reading = SensorReadingModel(
    x: 0.123,
    y: -0.456,
    z: 0.789,
    stdDev: 0.01,
    capturedAt: DateTime(2026, 12, 9, 10, 30),
  );

  Future<void> pumpAxes(WidgetTester tester, {required String unit}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SensorAxesWidget(
              title: 'Accelerometer',
              unit: unit,
              reading: reading,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('each axis letter shares the vertical centre of its value', (
    tester,
  ) async {
    await pumpAxes(tester, unit: 'm/s²');

    for (final pair in const [
      ('X', '0.123'),
      ('Y', '-0.456'),
      ('Z', '0.789'),
    ]) {
      final letter = tester.getCenter(find.text(pair.$1)).dy;
      final value = tester.getCenter(find.text(pair.$2)).dy;
      expect(
        (letter - value).abs(),
        lessThanOrEqualTo(2),
        reason: '${pair.$1} letter and its value must share one line',
      );
    }
  });

  testWidgets('the Y letter sits below the X value', (tester) async {
    await pumpAxes(tester, unit: 'm/s²');

    final yLetter = tester.getCenter(find.text('Y')).dy;
    final xValue = tester.getCenter(find.text('0.123')).dy;
    expect(yLetter, greaterThan(xValue));
  });

  testWidgets('the letter is left of its own value', (tester) async {
    await pumpAxes(tester, unit: 'm/s²');

    expect(
      tester.getCenter(find.text('X')).dx,
      lessThan(tester.getCenter(find.text('0.123')).dx),
    );
  });

  // Round 5 item 18: axis colours and a Total row.
  testWidgets('Total of (3, 4, 12) is 13.000', (tester) async {
    final big = SensorReadingModel(
      x: 3,
      y: 4,
      z: 12,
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
          body: SensorAxesWidget(
            title: 'Gyroscope',
            unit: 'rad/s',
            reading: big,
          ),
        ),
      ),
    );
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('13.000'), findsOneWidget);
  });

  testWidgets('no reading shows dashes for all axes and Total', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SensorAxesWidget(title: 'Accelerometer', unit: 'm/s²'),
        ),
      ),
    );
    expect(find.text('–'), findsNWidgets(4));
  });

  test('the three axis colours are distinct in both themes', () {
    for (final t in [AppTokens.dark, AppTokens.light]) {
      expect({t.axisX, t.axisY, t.axisZ}.length, 3);
    }
  });

  test('axis colours reach 7:1 contrast on card and field fills', () {
    double ratio(Color a, Color b) {
      final la = a.computeLuminance(), lb = b.computeLuminance();
      return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
    }

    for (final t in [AppTokens.dark, AppTokens.light]) {
      for (final c in [t.axisX, t.axisY, t.axisZ]) {
        for (final bg in [t.surface, t.cardFill, t.fieldFill]) {
          expect(ratio(c, bg), greaterThanOrEqualTo(7));
        }
      }
    }
  });

  // Round 5 item 17: tilt only for the accelerometer.
  testWidgets('gyroscope label has no Tilt, accelerometer keeps it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpAxes(tester, unit: 'rad/s');
    expect(find.bySemanticsLabel(RegExp('Tilt')), findsNothing);
    await pumpAxes(tester, unit: 'm/s²');
    expect(find.bySemanticsLabel(RegExp('Tilt')), findsOneWidget);
    handle.dispose();
  });
}
