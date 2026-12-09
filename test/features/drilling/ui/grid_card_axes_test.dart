import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_grid_card_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 8, 10, 30);

DrillingActivityModel _activity({
  SensorReadingModel? accelerometer,
  SensorReadingModel? gyroscope,
}) => DrillingActivityModel(
  id: 1,
  uuid: 'uuid-1',
  holeId: 'DH-1',
  activityDate: DateTime(2026, 12, 8),
  workStatus: WorkStatus.complete,
  photoPath: null,
  accelerometer: accelerometer,
  gyroscope: gyroscope,
  recordStatus: RecordStatus.draft,
  createdAt: _now,
  updatedAt: _now,
  submittedAt: null,
);

SensorReadingModel _reading(double x, double y, double z) =>
    SensorReadingModel(x: x, y: y, z: z, stdDev: 0, capturedAt: _now);

Future<void> _pumpCard(
  WidgetTester tester,
  DrillingActivityModel activity, {
  double width = 360,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width / 2,
              child: ActivityGridCardWidget(activity: activity, onTap: () {}),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final tokens = AppTokens.light;
  final card = find.byType(ActivityGridCardWidget);

  testWidgets('shows X, Y, Z letters in axis colours for both sensors', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(1, 2, 9.5),
        gyroscope: _reading(0.5, 0.5, 0.5),
      ),
    );

    expect(
      find.descendant(of: card, matching: find.text('X')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: card, matching: find.text('Y')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: card, matching: find.text('Z')),
      findsNWidgets(2),
    );
    expect(find.text(en.accelerometer), findsOneWidget);
    expect(find.text(en.gyroscope), findsOneWidget);

    Color letterColor(String axis) {
      final letter = tester.widget<Text>(
        find.byKey(ValueKey('grid-axis-letter-$axis')).first,
      );
      return letter.style!.color!;
    }

    expect(letterColor('X'), tokens.axisX);
    expect(letterColor('Y'), tokens.axisY);
    expect(letterColor('Z'), tokens.axisZ);
  });

  testWidgets('X, Y, Z values sit on one row for both sensors', (tester) async {
    // Wide enough that the test font never wraps the cells.
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(-0.3, -0.1, 9.8),
        gyroscope: _reading(0.5, 0.5, 0.5),
      ),
      width: 560,
    );

    final accelY = tester.getCenter(find.text('-0.3')).dy;
    final gyroY = tester.getCenter(find.text('0.5').first).dy;
    expect(tester.getCenter(find.text('-0.1')).dy, closeTo(accelY, 0.5));
    expect(tester.getCenter(find.text('9.8')).dy, closeTo(accelY, 0.5));
    expect(tester.getCenter(find.text('0.5').at(1)).dy, closeTo(gyroY, 0.5));
    expect(tester.getCenter(find.text('0.5').at(2)).dy, closeTo(gyroY, 0.5));
  });

  testWidgets('all sensor values use the same font size', (tester) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(-0.3, -0.1, 9.8),
        gyroscope: _reading(0, 0, 0),
      ),
    );

    final sizes = <double?>{};
    for (final text in ['-0.3', '-0.1', '9.8', '0.0']) {
      final widget = tester.widget<Text>(
        find.descendant(of: card, matching: find.text(text)).first,
      );
      sizes.add(widget.style?.fontSize);
    }
    expect(sizes, hasLength(1));
    expect(sizes.single, greaterThanOrEqualTo(12));
  });

  testWidgets('no overflow at 320 dp width with 200% text scale', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(-10.5, -10.5, 19.6),
        gyroscope: _reading(-1.2, 0.3, 0.7),
      ),
      width: 320,
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('DH-1'), findsOneWidget);
  });

  testWidgets('status keeps its accessible label', (tester) async {
    await _pumpCard(tester, _activity());

    expect(
      find.descendant(
        of: card,
        matching: find.bySemanticsLabel(RegExp(en.statusComplete)),
      ),
      findsWidgets,
    );
  });

  testWidgets('empty sensors show dashes', (tester) async {
    await _pumpCard(tester, _activity());

    expect(
      find.descendant(of: card, matching: find.text('–')),
      findsNWidgets(6),
    );
  });
}
