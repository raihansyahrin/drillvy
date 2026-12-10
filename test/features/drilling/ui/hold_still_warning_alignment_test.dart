import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: SensorCaptureWidget(
            title: 'Accelerometer',
            unit: 'm/s²',
            scale: 10,
            reading: null,
            isCapturing: false,
            isUnsteady: true,
            readOnly: false,
            onCapture: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _warningIcon() => find.byWidgetPredicate(
  (w) => w is AppIcon && w.icon == AppIcons.warningTriangle,
);

void main() {
  const holdStill = 'Phone moved. Retake for a steadier value.';

  testWidgets('warning icon is vertically centered on the one-line text', (
    tester,
  ) async {
    await _pump(tester, size: const Size(1200, 844));
    expect(
      tester.getRect(find.text(holdStill)).height,
      lessThan(14 * 1.4 * 1.5),
    );
    final iconCenter = tester.getCenter(_warningIcon()).dy;
    final textCenter = tester.getCenter(find.text(holdStill)).dy;
    expect((iconCenter - textCenter).abs(), lessThanOrEqualTo(1));
  });

  testWidgets(
    'warning icon aligns with first line when text wraps at 200% scale, 320 dp',
    (tester) async {
      await _pump(tester, size: const Size(320, 640), textScale: 2);
      final text = find.text(holdStill);
      final textRect = tester.getRect(text);
      // Text is 14 sp * 1.4 line height, scaled by 200%: first line center is
      // the top plus half of one line box.
      final firstLineCenter = textRect.top + (14 * 2 * 1.4) / 2;
      final iconCenter = tester.getCenter(_warningIcon()).dy;
      expect(
        textRect.height,
        greaterThan(14 * 2 * 1.4 * 1.5),
        reason: 'text should wrap',
      );
      expect((iconCenter - firstLineCenter).abs(), lessThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
    },
  );
}
