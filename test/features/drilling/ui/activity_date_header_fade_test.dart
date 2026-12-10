import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/header_fade_background.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_date_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _boundaryKey = Key('page-boundary');
const _viewWidth = 390.0;
const _viewHeight = 844.0;

/// Header right edge, away from the label. Sampled at x = width - 4.
const _sampleX = 386;
const _tolerance = 4;

class _Frame {
  _Frame(this.width, this.rgba);

  final int width;
  final Uint8List rgba;

  /// RGBA bytes at (x, y).
  List<int> at(int x, int y) {
    final i = (y * width + x) * 4;
    return rgba.sublist(i, i + 4);
  }
}

Future<_Frame> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_boundaryKey),
  );
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = (await tester.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  ))!;
  return _Frame(image.width, data.buffer.asUint8List());
}

void _expectSameColor(List<int> a, List<int> b, String reason) {
  for (var c = 0; c < 3; c++) {
    expect((a[c] - b[c]).abs(), lessThanOrEqualTo(_tolerance), reason: reason);
  }
}

int _maxDiff(List<int> a, List<int> b) {
  var max = 0;
  for (var c = 0; c < 3; c++) {
    max = (a[c] - b[c]).abs() > max ? (a[c] - b[c]).abs() : max;
  }
  return max;
}

Future<void> _pumpPage(
  WidgetTester tester, {
  required ThemeData theme,
  required ScrollController controller,
  required List<Widget> slivers,
}) async {
  tester.view.physicalSize = const Size(_viewWidth, _viewHeight);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: RepaintBoundary(
        key: _boundaryKey,
        child: Scaffold(
          body: HeaderFadeBackground(
            child: CustomScrollView(controller: controller, slivers: slivers),
          ),
        ),
      ),
    ),
  );
}

void main() {
  for (final entry in {
    'dark': AppTheme.dark(),
    'light': AppTheme.light(),
  }.entries) {
    testWidgets(
      '${entry.key}: pinned date header matches the page fade at two scroll positions',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        // Spacer 120 puts the header inside the 320 dp fade area. Offset 60
        // moves it to y = 60 while it stays pinned from above.
        await _pumpPage(
          tester,
          theme: entry.value,
          controller: controller,
          slivers: const [
            SliverToBoxAdapter(child: SizedBox(height: 120)),
            SliverPersistentHeader(
              pinned: true,
              delegate: ActivityDateHeaderDelegate('LAST 7 DAYS'),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 1200)),
          ],
        );
        await tester.pumpAndSettle();

        final headerRows = <int>[];
        final headerColors = <List<int>>[];
        for (final offset in [0.0, 60.0]) {
          controller.jumpTo(offset);
          await tester.pump();
          final top = tester
              .getTopLeft(find.byType(ActivityDateHeader))
              .dy
              .round();
          final frame = await _capture(tester);
          final header = frame.at(_sampleX, top + 18);
          final above = frame.at(_sampleX, top - 2);
          final below = frame.at(_sampleX, top + 38);

          _expectSameColor(
            header,
            above,
            'header at y=$top must match page just above it',
          );
          _expectSameColor(
            header,
            below,
            'header at y=$top must match page just below it',
          );
          headerRows.add(top);
          headerColors.add(header);
        }

        expect(headerRows, [120, 60]);
        // The painted colour follows the header's global y (repaint on scroll).
        expect(
          _maxDiff(headerColors[0], headerColors[1]),
          greaterThan(1),
          reason: 'header colour must change when it moves over the gradient',
        );
      },
    );

    testWidgets(
      '${entry.key}: cards under the pinned date header do not show through',
      (tester) async {
        const cardRed = Color(0xFFFF0000);
        final controller = ScrollController(initialScrollOffset: 100);
        addTearDown(controller.dispose);
        await _pumpPage(
          tester,
          theme: entry.value,
          controller: controller,
          slivers: const [
            SliverPersistentHeader(
              pinned: true,
              delegate: ActivityDateHeaderDelegate('LAST 7 DAYS'),
            ),
            SliverToBoxAdapter(
              child: SizedBox(height: 600, child: ColoredBox(color: cardRed)),
            ),
          ],
        );
        await tester.pumpAndSettle();

        final top = tester
            .getTopLeft(find.byType(ActivityDateHeader))
            .dy
            .round();
        final frame = await _capture(tester);
        final header = frame.at(_sampleX, top + 18);

        // A transparent header would show pure red from the card below.
        final distanceFromRed =
            (header[0] - 0xFF).abs() + header[1] + header[2];
        expect(
          distanceFromRed,
          greaterThan(100),
          reason: 'header pixel $header looks like the card behind it',
        );
      },
    );
  }
}
