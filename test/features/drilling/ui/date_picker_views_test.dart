import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/ui/widgets/app_date_picker_sheet.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester,
  DateTime initial, {
  DateTime? last,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AppDatePickerSheet(
            initialDate: initial,
            firstDate: DateTime(2025, 3, 15),
            lastDate: last ?? DateTime(2026, 12, 9),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapPrev(WidgetTester t) async {
  await t.tap(find.byTooltip('Previous month'));
  await t.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester t) async {
  await t.tap(find.byTooltip('Next month'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('day view moves month by month and stops at the bounds', (
    tester,
  ) async {
    await _pump(tester, DateTime(2025, 4, 10));
    await _tapPrev(tester);
    expect(find.text('March 2025'), findsOneWidget);
    // Before March 2025 the previous button is disabled.
    await tester.tap(find.byTooltip('Previous month'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('March 2025'), findsOneWidget);
    await _tapNext(tester);
    expect(find.text('April 2025'), findsOneWidget);
  });

  testWidgets('month view shifts the year, year view picks a year', (
    tester,
  ) async {
    await _pump(tester, DateTime(2026, 1, 10));
    await tester.tap(find.text('January 2026'));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    await _tapPrev(tester);
    expect(find.text('2025'), findsOneWidget);
    await _tapNext(tester);
    expect(find.text('2026'), findsOneWidget);

    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    expect(find.text('2025 – 2026'), findsOneWidget);
    // First year: January is before the first date, so the month clamps.
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
  });

  testWidgets('picking the last year clamps the month to the last date', (
    tester,
  ) async {
    await _pump(tester, DateTime(2025, 12, 1));
    await tester.tap(find.text('December 2025'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026').last);
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    // A month after December is not allowed in the last year.
    await tester.tap(find.byTooltip('Next month'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
  });

  testWidgets('the header cycles day, month and year views back to day', (
    tester,
  ) async {
    await _pump(tester, DateTime(2026, 1, 10));
    await tester.tap(find.text('January 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025 – 2026'));
    await tester.pumpAndSettle();
    expect(find.text('January 2026'), findsOneWidget);
  });

  testWidgets('picking the last year moves a later month back to the last', (
    tester,
  ) async {
    await _pump(tester, DateTime(2025, 12, 1), last: DateTime(2026, 6, 9));
    await tester.tap(find.text('December 2025'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026'));
    await tester.pumpAndSettle();
    expect(find.text('2025 – 2026'), findsOneWidget);
  });
}
