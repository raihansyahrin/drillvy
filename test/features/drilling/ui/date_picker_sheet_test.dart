import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpDateField(
    WidgetTester tester, {
    required DateTime? date,
    required ValueChanged<DateTime> onChanged,
    Locale locale = const Locale('id'),
    ThemeData? theme,
    double textScale = 1.0,
    Size size = const Size(400, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: theme ?? AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DateFieldWidget(
              date: date,
              readOnly: false,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('N2 Custom DatePicker bottom sheet', () {
    testWidgets(
      'opens BottomSheet with Pilih tanggal, Monday-first grid, >= 48 dp cells, and selects day',
      (tester) async {
        DateTime? picked;
        final initial = DateTime(2026, 12, 9);
        await pumpDateField(
          tester,
          date: initial,
          onChanged: (d) => picked = d,
        );

        await tester.tap(find.byType(DateFieldWidget));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(find.text('Pilih tanggal'), findsOneWidget);

        // Dec 7, 2026 is Monday and Dec 13, 2026 is Sunday on the same row.
        final dec7 = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('7'),
        );
        final dec13 = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('13'),
        );
        expect(
          tester.getTopLeft(dec7).dx,
          lessThan(tester.getTopLeft(dec13).dx),
        );
        expect(
          tester.getTopLeft(dec7).dy,
          closeTo(tester.getTopLeft(dec13).dy, 2.0),
        );

        // Day cell touch target >= 48 dp.
        final cellSize = tester.getSize(dec7);
        expect(cellSize.width, greaterThanOrEqualTo(48));
        expect(cellSize.height, greaterThanOrEqualTo(48));

        // Select Dec 7 and confirm with Pilih.
        await tester.tap(dec7);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih'));
        await tester.pumpAndSettle();

        expect(picked, DateTime(2026, 12, 7));
      },
    );

    testWidgets('supports switching month and year, and cancels with Batal', (
      tester,
    ) async {
      DateTime? picked;
      await pumpDateField(
        tester,
        date: DateTime(2026, 12, 9),
        onChanged: (d) => picked = d,
      );

      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();

      // Tap month+year header to open month grid, then year list.
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.textContaining('2026'),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to year list via header or select month + year 2025.
      final yearHeader = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('2026'),
      );
      if (yearHeader.evaluate().isNotEmpty) {
        await tester.tap(yearHeader.first);
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('2025'),
        ),
      );
      await tester.pumpAndSettle();

      // Select January if month grid is open, otherwise tap day 15.
      final janFinder = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.textContaining('Jan'),
      );
      if (janFinder.evaluate().isNotEmpty) {
        await tester.tap(janFinder.first);
        await tester.pumpAndSettle();
      }

      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('15'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pilih'));
      await tester.pumpAndSettle();

      expect(picked?.year, 2025);
      expect(picked?.day, 15);

      // Cancel keeps picked unchanged.
      picked = null;
      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(picked, isNull);
    });

    testWidgets(
      'disables future dates after today and exposes selected day semantics',
      (tester) async {
        final handle = tester.ensureSemantics();
        final now = DateUtils.dateOnly(DateTime.now());
        DateTime? picked;
        await pumpDateField(
          tester,
          date: now,
          onChanged: (d) => picked = d,
        );

        await tester.tap(find.byType(DateFieldWidget));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(RegExp('terpilih', caseSensitive: false)),
          findsWidgets,
        );

        final daysInMonth = DateUtils.getDaysInMonth(now.year, now.month);
        if (now.day < daysInMonth) {
          final tomorrow = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('${now.day + 1}'),
          );
          await tester.tap(tomorrow);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Pilih'));
          await tester.pumpAndSettle();
          expect(picked, now);
        } else {
          // At month end, next-month chevron cannot move past current month.
          final nextChevron = find.descendant(
            of: find.byType(BottomSheet),
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.navArrowRight,
            ),
          );
          await tester.tap(nextChevron);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Pilih'));
          await tester.pumpAndSettle();
          expect(picked, now);
        }

        handle.dispose();
      },
    );

    testWidgets('renders without overflow at 320 dp and 200% text scale', (
      tester,
    ) async {
      await pumpDateField(
        tester,
        date: DateTime(2026, 12, 9),
        onChanged: (_) {},
        textScale: 2.0,
        size: const Size(320, 640),
      );

      await tester.tap(find.byType(DateFieldWidget));
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
