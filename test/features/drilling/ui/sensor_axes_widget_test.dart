import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

SensorReadingModel _reading(double x, double y, double z) => SensorReadingModel(
  x: x,
  y: y,
  z: z,
  stdDev: 0.01,
  capturedAt: DateTime(2026, 12, 8),
);

Future<void> _pump(
  WidgetTester tester, {
  required String unit,
  required double scale,
  required SensorReadingModel reading,
}) async {
  // Narrowest common phone width, where gyro cells are tightest.
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SensorAxesWidget(
            title: 'Test',
            unit: unit,
            scale: scale,
            reading: reading,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpCard(
  WidgetTester tester, {
  required String unit,
  required double scale,
  required String locale,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SensorAxesWidget(
          title: 'Test',
          unit: unit,
          scale: scale,
          reading: _reading(0.1, 0.2, 9.8),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('accelerometer captions explain the picture and average (en)', (
    tester,
  ) async {
    await _pumpCard(tester, unit: 'm/s²', scale: 10, locale: 'en');
    expect(
      find.text('Gravity direction against the X, Y, Z axes'),
      findsOneWidget,
    );
    expect(find.text('Average of the last 1 second'), findsOneWidget);
  });

  testWidgets('gyroscope caption states the range in rad/s (en)', (
    tester,
  ) async {
    await _pumpCard(tester, unit: 'rad/s', scale: 5, locale: 'en');
    expect(
      find.text('Bars show rotation speed from -5 to +5 rad/s'),
      findsOneWidget,
    );
    expect(find.text('Average of the last 1 second'), findsOneWidget);
  });

  testWidgets('captions are translated to Indonesian (id)', (tester) async {
    await _pumpCard(tester, unit: 'rad/s', scale: 5, locale: 'id');
    expect(
      find.text('Bar menunjukkan kecepatan putar dari -5 sampai +5 rad/s'),
      findsOneWidget,
    );
    expect(find.text('Rata-rata 1 detik terakhir'), findsOneWidget);
    await _pumpCard(tester, unit: 'm/s²', scale: 10, locale: 'id');
    expect(find.text('Arah gravitasi terhadap sumbu X, Y, Z'), findsOneWidget);
  });

  testWidgets('picture uses the same X, Y, Z colours as the value rows', (
    tester,
  ) async {
    await _pumpCard(tester, unit: 'm/s²', scale: 10, locale: 'en');
    final painter =
        tester
                .widget<CustomPaint>(
                  find.byWidgetPredicate(
                    (w) =>
                        w is CustomPaint && w.painter is IsometricAxesPainter,
                  ),
                )
                .painter!
            as IsometricAxesPainter;
    final tokens = AppTokens.dark;
    expect(painter.axisX, tokens.axisX);
    expect(painter.axisY, tokens.axisY);
    expect(painter.axisZ, tokens.axisZ);
    expect(painter.arrowColor, tokens.textPrimary);
  });

  for (final (unit, scale) in [('rad/s', 5.0), ('m/s²', 10.0)]) {
    for (final values in [(-0.033, 0.173, 0.098), (-12.345, 1.0, 2.0)]) {
      testWidgets('all axis values share one size ($unit, $values)', (
        tester,
      ) async {
        await _pump(
          tester,
          unit: unit,
          scale: scale,
          reading: _reading(values.$1, values.$2, values.$3),
        );
        final texts = [
          for (final v in [values.$1, values.$2, values.$3])
            v.toStringAsFixed(3),
        ];
        final heights = [
          for (final t in texts) tester.getRect(find.text(t)).height,
        ];
        final fontSizes = [
          for (final t in texts)
            tester.widget<Text>(find.text(t)).style?.fontSize,
        ];
        expect(heights.toSet(), hasLength(1));
        expect(fontSizes.toSet(), hasLength(1));
      });
    }
  }

  test('isometric painter repaints only when a value or color changes', () {
    const base = IsometricAxesPainter(
      x: 0.1,
      y: 0.2,
      z: 9.8,
      axisX: Colors.red,
      axisY: Colors.green,
      axisZ: Colors.blue,
      tickColor: Colors.grey,
      arrowColor: Colors.white,
    );
    IsometricAxesPainter copy({double? x, double? z, Color? arrow}) =>
        IsometricAxesPainter(
          x: x ?? base.x,
          y: base.y,
          z: z ?? base.z,
          axisX: base.axisX,
          axisY: base.axisY,
          axisZ: base.axisZ,
          tickColor: base.tickColor,
          arrowColor: arrow ?? base.arrowColor,
        );

    expect(base.shouldRepaint(copy()), isFalse);
    expect(base.shouldRepaint(copy(x: 0.5)), isTrue);
    expect(base.shouldRepaint(copy(z: 9.0)), isTrue);
    expect(base.shouldRepaint(copy(arrow: Colors.black)), isTrue);
  });
}
