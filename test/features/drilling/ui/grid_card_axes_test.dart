import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_grid_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_pill_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 8, 10, 30);

DrillingActivityModel _activity({
  SensorReadingModel? accelerometer,
  SensorReadingModel? gyroscope,
  WorkStatus? workStatus = WorkStatus.complete,
}) => DrillingActivityModel(
  id: 1,
  uuid: 'uuid-1',
  holeId: 'DH-1',
  activityDate: DateTime(2026, 12, 8),
  workStatus: workStatus,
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

bool _inside(Rect outer, Rect inner) =>
    outer.inflate(0.5).contains(inner.topLeft) &&
    outer.inflate(0.5).contains(inner.bottomRight);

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
    // Width is capped at 85% of the photo. The shared pill wraps its text
    // downward at 200%, so only the horizontal bounds are checked here.
    final photo = tester.getRect(find.byKey(const ValueKey('grid-photo')));
    final pill = tester.getRect(find.byKey(const ValueKey('grid-status-pill')));
    expect(pill.left, greaterThanOrEqualTo(photo.left));
    expect(pill.right, lessThanOrEqualTo(photo.right));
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

  testWidgets('status pill sits inside the photo with the right text', (
    tester,
  ) async {
    final photo = find.byKey(const ValueKey('grid-photo'));
    final pill = find.byKey(const ValueKey('grid-status-pill'));

    await _pumpCard(tester, _activity());
    expect(pill, findsOneWidget);
    expect(
      find.descendant(of: pill, matching: find.text(en.statusComplete)),
      findsOneWidget,
    );
    expect(_inside(tester.getRect(photo), tester.getRect(pill)), isTrue);

    await _pumpCard(tester, _activity(workStatus: WorkStatus.notComplete));
    expect(
      find.descendant(of: pill, matching: find.text(en.statusNotComplete)),
      findsOneWidget,
    );
    expect(_inside(tester.getRect(photo), tester.getRect(pill)), isTrue);
  });

  testWidgets('status pill uses the list-card pill widget on the photo', (
    tester,
  ) async {
    await _pumpCard(tester, _activity());

    final pill = find.byKey(const ValueKey('grid-status-pill'));
    expect(
      find.descendant(of: pill, matching: find.byType(WorkStatusPillWidget)),
      findsOneWidget,
    );
    expect(
      _inside(
        tester.getRect(find.byKey(const ValueKey('grid-photo'))),
        tester.getRect(pill),
      ),
      isTrue,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('grid-hole-id'))).top,
      greaterThan(
        tester.getRect(find.byKey(const ValueKey('grid-photo'))).bottom,
      ),
    );
  });

  testWidgets('two 1 dp dividers span the card width', (tester) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(1, 2, 9.5),
        gyroscope: _reading(0.5, 0.5, 0.5),
      ),
    );

    final dividers = find.descendant(of: card, matching: find.byType(Divider));
    expect(dividers, findsNWidgets(2));
    final photoWidth = tester
        .getSize(find.byKey(const ValueKey('grid-photo')))
        .width;
    for (var i = 0; i < 2; i++) {
      final size = tester.getSize(dividers.at(i));
      expect(size.height, 1);
      expect(size.width, closeTo(photoWidth, 0.5));
    }
  });

  testWidgets('date shows under the hole id in the list-card format', (
    tester,
  ) async {
    await _pumpCard(tester, _activity());

    expect(
      tester.widget<Text>(find.byKey(const ValueKey('grid-date'))).data,
      AppDateFormat.date(DateTime(2026, 12, 8), 'en'),
    );
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('grid-date'))).dy,
      greaterThan(
        tester.getBottomLeft(find.byKey(const ValueKey('grid-hole-id'))).dy -
            0.5,
      ),
    );
  });

  testWidgets('three sensor cells are split by 1 dp vertical hairlines', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(-0.0, 0.0, 0.0),
        gyroscope: _reading(0.5, 0.5, 0.5),
      ),
      width: 560,
    );

    final lines = find.byKey(const ValueKey('grid-vertical-divider'));
    expect(lines, findsNWidgets(4));
    final letterY = tester
        .getSize(find.byKey(const ValueKey('grid-axis-letter-X')).first)
        .height;
    for (var i = 0; i < 4; i++) {
      final size = tester.getSize(lines.at(i));
      expect(size.width, 1);
      expect(size.height, closeTo(letterY, 1));
    }
    // First sensor: one line between X and Y, one between Y and Z.
    final x = tester.getRect(
      find.byKey(const ValueKey('grid-axis-letter-X')).first,
    );
    final y = tester.getRect(
      find.byKey(const ValueKey('grid-axis-letter-Y')).first,
    );
    expect(tester.getCenter(lines.at(0)).dx, greaterThan(x.right));
    expect(tester.getCenter(lines.at(0)).dx, lessThan(y.left));
  });

  testWidgets('no overflow at 320 dp width with 100% text scale', (
    tester,
  ) async {
    await _pumpCard(
      tester,
      _activity(
        accelerometer: _reading(-10.5, -10.5, 19.6),
        gyroscope: _reading(-1.2, 0.3, 0.7),
      ),
      width: 320,
    );

    // Too wide for one row at this width: the cells wrap, no overflow.
    expect(tester.takeException(), isNull);
    expect(find.text('-10.5'), findsNWidgets(2));
    expect(find.text('19.6'), findsOneWidget);
  });

  testWidgets('no-photo placeholder also shows the status overlay and date', (
    tester,
  ) async {
    await _pumpCard(tester, _activity(workStatus: WorkStatus.notComplete));

    expect(find.byKey(const ValueKey('grid-date')), findsOneWidget);
    final pill = find.byKey(const ValueKey('grid-status-pill'));
    expect(
      find.descendant(of: pill, matching: find.text(en.statusNotComplete)),
      findsOneWidget,
    );
    expect(
      _inside(
        tester.getRect(find.byKey(const ValueKey('grid-photo'))),
        tester.getRect(pill),
      ),
      isTrue,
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
