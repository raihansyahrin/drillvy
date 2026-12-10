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
  _isoPhysicsTests();

  for (final (width, dim) in [(390.0, 132.0), (320.0, 112.0)]) {
    testWidgets('picture is ${dim.toInt()} dp at ${width.toInt()} dp wide', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SensorAxesWidget(
                title: 'Accel',
                unit: 'm/s²',
                scale: 10,
                reading: SensorReadingModel(
                  x: 0.1,
                  y: 9.8,
                  z: 0.15,
                  stdDev: 0.04,
                  capturedAt: DateTime(2026),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final picture = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is IsometricAxesPainter,
      );
      expect(tester.getSize(picture), Size(dim, dim));
      // The value rows keep their full 22 sp font at both sizes.
      final valueText = tester.widget<Text>(find.text('9.800'));
      expect(valueText.style?.fontSize, 22);
    });
  }
  testWidgets('accelerometer captions explain the picture and average (en)', (
    tester,
  ) async {
    await _pumpCard(tester, unit: 'm/s²', scale: 10, locale: 'en');
    expect(
      find.text('Arrow: measured acceleration. At rest it points up.'),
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
    expect(
      find.text('Panah: percepatan terukur. Saat diam menunjuk ke atas.'),
      findsOneWidget,
    );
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
      backgroundColor: Colors.black,
      borderColor: Colors.grey,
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
          backgroundColor: base.backgroundColor,
          borderColor: base.borderColor,
        );

    expect(base.shouldRepaint(copy()), isFalse);
    expect(base.shouldRepaint(copy(x: 0.5)), isTrue);
    expect(base.shouldRepaint(copy(z: 9.0)), isTrue);
    expect(base.shouldRepaint(copy(arrow: Colors.black)), isTrue);
  });
}

/// Distance from [p] to the segment [a]-[b].
double _distToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final t = ((p - a).dx * ab.dx + (p - a).dy * ab.dy) / ab.distanceSquared;
  return (p - (a + ab * t.clamp(0.0, 1.0))).distance;
}

void _isoPhysicsTests() {
  const size = Size(96, 96);
  // Screen y grows down, so "up" means dy < 0.
  test('isoProject: X lower-left, Y lower-right, Z up', () {
    final ex = isoProject(1, 0, 0);
    final ey = isoProject(0, 1, 0);
    final ez = isoProject(0, 0, 1);
    expect(ex.dx, lessThan(0));
    expect(ex.dy, greaterThan(0));
    expect(ey.dx, greaterThan(0));
    expect(ey.dy, greaterThan(0));
    expect(ez.dx, closeTo(0, 1e-9));
    expect(ez.dy, lessThan(0));
    // Right-handed with Z up: X to Y turns counter-clockwise seen from above.
    // Flip y to get the usual math orientation, then take the 2D cross product.
    final cross = ex.dx * -ey.dy - (-ex.dy) * ey.dx;
    expect(cross, greaterThan(0));
  });

  test('gravity at rest (z up) puts the arrow tip straight above origin', () {
    final g = isoGeometry(size, 0, 0, 9.81);
    expect(g.tip!.dx, closeTo(g.center.dx, 1e-9));
    expect(g.tip!.dy, lessThan(g.center.dy));
  });

  test('x = 9.81 points the arrow lower-left, y = 9.81 lower-right', () {
    final gx = isoGeometry(size, 9.81, 0, 0);
    expect(gx.tip!.dx, lessThan(gx.center.dx));
    expect(gx.tip!.dy, greaterThan(gx.center.dy));
    final gy = isoGeometry(size, 0, 9.81, 0);
    expect(gy.tip!.dx, greaterThan(gy.center.dx));
    expect(gy.tip!.dy, greaterThan(gy.center.dy));
  });

  test('letters never touch an axis line or the vector tip dot', () {
    const readings = [
      (null, null, null),
      (0.0, 0.0, 9.81),
      (9.81, 0.0, 0.0),
      (0.0, 9.81, 0.0),
      (-9.81, 0.0, 0.0),
      (12.0, -12.0, 12.0),
      (-0.03, 0.17, 0.1),
      (0.1, 9.8, 0.15),
      (9.8, 0.0, 0.0),
      (0.0, 0.0, 9.8),
      (-9.8, 0.0, 0.0),
    ];
    for (final (x, y, z) in readings) {
      final g = isoGeometry(size, x, y, z);
      final dirs = [
        isoProject(1, 0, 0),
        isoProject(0, 1, 0),
        isoProject(0, 0, 1),
      ];
      for (var i = 0; i < 3; i++) {
        final label = g.labels[i];
        // Letter disc is radius 9, the dot radius 3 (mirror the painter).
        expect(label.dx - 9, greaterThanOrEqualTo(0), reason: '$x,$y,$z');
        expect(label.dy - 9, greaterThanOrEqualTo(0), reason: '$x,$y,$z');
        expect(label.dx + 9, lessThanOrEqualTo(size.width));
        expect(label.dy + 9, lessThanOrEqualTo(size.height));
        for (final d in dirs) {
          final a = g.center - d * g.axisLength;
          final b = g.center + d * g.axisLength;
          expect(
            _distToSegment(label, a, b),
            greaterThan(9),
            reason: '$x,$y,$z',
          );
        }
        if (g.tip != null) {
          expect((label - g.tip!).distance, greaterThan(9 + 3));
        }
      }
    }
  });

  // Both picture sizes the widget uses (132 dp, and 112 dp under 340 dp).
  for (final dim in [132.0, 112.0]) {
    test('arrow tip and stair path stay inside the padding at $dim dp', () {
      // Mirrors _isoPad (14) in the widget, which is private.
      const pad = 14.0;
      final box = Size(dim, dim);
      const readings = [
        (0.1, 9.8, 0.15),
        (9.8, 0.0, 0.0),
        (0.0, 0.0, 9.8),
        (-9.8, 0.0, 0.0),
        (12.0, -12.0, 12.0),
      ];
      for (final (x, y, z) in readings) {
        final g = isoGeometry(box, x, y, z);
        final tip = g.tip!;
        expect(tip.dx, inInclusiveRange(pad, dim - pad), reason: '$x,$y,$z');
        expect(tip.dy, inInclusiveRange(pad, dim - pad), reason: '$x,$y,$z');
        // The stair corner (X then Y) is the farthest guide point.
        final corner = g.center + isoProject(x, y, 0) * g.scale;
        expect(
          (corner - g.center).distance,
          lessThanOrEqualTo(g.axisLength),
          reason: '$x,$y,$z',
        );
      }
    });
  }

  test(
    'realistic reading (0.1, 9.8, 0.15) draws a visible arrow at 132 dp',
    () {
      final g = isoGeometry(const Size(132, 132), 0.1, 9.8, 0.15);
      expect(g.axisLength, greaterThanOrEqualTo(40));
      // The arrow should cover a real part of the picture, not a dot.
      expect((g.tip! - g.center).distance, greaterThan(25));
    },
  );

  test('bubbleOffset clamps a large reading to the ring', () {
    final offset = bubbleOffset(30, 0, 50);
    expect(offset.dx, closeTo(50, 0.001));
    expect(offset.dy, closeTo(0, 0.001));
  });
}
