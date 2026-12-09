import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_axes_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 4 sensors (C14): accelerometer = 132 dp bubble level + X/Y/Z rows +
// tilt caption; gyroscope = three centered bars with one scale line.
// Assumption: the bubble is a CustomPaint of exactly 132 x 132; no new names.
// Owner decision (R7-5): accelerometer shows an isometric pseudo-3D view.

SensorReadingModel _accel({
  required double x,
  required double y,
  required double z,
}) => SensorReadingModel(
  x: x,
  y: y,
  z: z,
  stdDev: 0.01,
  capturedAt: DateTime(2026, 12, 8),
);

Future<void> _pump(
  WidgetTester tester, {
  required String title,
  required String unit,
  required double scale,
  SensorReadingModel? reading,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: SensorCaptureWidget(
            title: title,
            unit: unit,
            scale: scale,
            reading: reading,
            isCapturing: false,
            isUnsteady: false,
            readOnly: false,
            onCapture: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('accelerometer shows a 132 dp bubble level', (tester) async {
    await _pump(
      tester,
      title: 'Akselerometer',
      unit: 'm/s²',
      scale: 10,
      reading: _accel(x: 0.1, y: 0.2, z: 9.8),
    );
    // The 132 dp box is the SizedBox that wraps the BubbleLevelPainter.
    final bubbleBox = find.ancestor(
      of: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is IsometricAxesPainter,
      ),
      matching: find.byType(SizedBox),
    );
    final sizes = bubbleBox.evaluate().map((e) {
      return tester.getSize(find.byElementPredicate((x) => x == e));
    });
    expect(sizes, contains(const Size(132, 132)));
  });

  testWidgets('accelerometer shows tilt in degrees with one decimal', (
    tester,
  ) async {
    // |g| = 9.81, z = 9.81 * cos(10 deg) => tilt = 10.0 deg.
    await _pump(
      tester,
      title: 'Akselerometer',
      unit: 'm/s²',
      scale: 10,
      reading: _accel(x: 1.7036, y: 0, z: 9.6604),
    );
    expect(find.textContaining('Kemiringan 10,0°'), findsOneWidget);
    expect(find.text('Rata-rata 1 detik terakhir'), findsOneWidget);
  });

  testWidgets('accelerometer rows show X Y Z with the value', (tester) async {
    await _pump(
      tester,
      title: 'Akselerometer',
      unit: 'm/s²',
      scale: 10,
      reading: _accel(x: 0.12, y: -0.03, z: 9.81),
    );
    expect(find.text('X'), findsOneWidget);
    expect(find.text('Y'), findsOneWidget);
    expect(find.text('Z'), findsOneWidget);
    expect(find.text('0.120'), findsOneWidget);
    expect(find.text('-0.030'), findsOneWidget);
  });

  testWidgets('before capture the level and rows show a muted dash', (
    tester,
  ) async {
    await _pump(tester, title: 'Akselerometer', unit: 'm/s²', scale: 10);
    expect(find.text('–'), findsWidgets);
    expect(find.textContaining('Kemiringan'), findsNothing);
  });

  testWidgets(
    'gyroscope has one plain caption under three bars, no scale row',
    (tester) async {
      await _pump(
        tester,
        title: 'Giroskop',
        unit: 'rad/s',
        scale: 5,
        reading: SensorReadingModel(
          x: 0.001,
          y: 0.002,
          z: 0.003,
          stdDev: 0.01,
          capturedAt: DateTime(2026, 12, 8),
        ),
      );
      expect(
        find.text('Bar menunjukkan kecepatan putar dari -5 sampai +5 rad/s'),
        findsOneWidget,
      );
      expect(find.text('Rata-rata 1 detik terakhir'), findsOneWidget);
      expect(find.text('-5'), findsNothing);
      expect(find.text('+5'), findsNothing);
      expect(find.byType(DivergingAxisBar), findsNWidgets(3));
      expect(tester.getSize(find.byType(DivergingAxisBar).first).height, 8);
    },
  );

  testWidgets('one Semantics label reads the accelerometer values and tilt', (
    tester,
  ) async {
    await _pump(
      tester,
      title: 'Akselerometer',
      unit: 'm/s²',
      scale: 10,
      reading: _accel(x: 1.7036, y: 0, z: 9.6604),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Akselerometer.*Kemiringan 10,0')),
      findsOneWidget,
    );
  });
}
