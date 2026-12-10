import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// Round 5 item 21: the full date (with year) is never cut and the status
// pill is never ellipsized, for a long Hole ID at narrow widths.
void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final now = DateTime(2026, 12, 9);
  final activity = DrillingActivityModel(
    id: 1,
    uuid: 'u',
    holeId: 'DH-VERY-LONG-HOLE-IDENTIFIER-2026-001',
    activityDate: now,
    workStatus: WorkStatus.notComplete,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );

  for (final (width, scale) in [(360.0, 1.3), (320.0, 1.0), (320.0, 1.3)]) {
    testWidgets('year and pill stay whole at ${width}dp x$scale', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(
              c,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: Scaffold(
            body: ActivityCardWidget(activity: activity, onTap: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final date = AppDateFormat.date(now, 'en');
      final dateFinder = find.text(date);
      expect(dateFinder, findsOneWidget);
      // R7-4: the date is always one row. It scales down instead of wrapping
      // or being cut.
      final dateText = tester.widget<Text>(dateFinder);
      expect(dateText.maxLines, 1);
      expect(dateText.softWrap, isFalse);
      expect(dateText.overflow, isNot(TextOverflow.ellipsis));
      expect(
        find.ancestor(of: dateFinder, matching: find.byType(FittedBox)),
        findsOneWidget,
      );
      final pill = find.text('Not Complete');
      expect(pill, findsOneWidget);
      final text = tester.widget<Text>(pill);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(text.maxLines, isNull);
      // Item 30: pill sits vertically centred on the right side of the card.
      final cardRect = tester.getRect(find.byType(ActivityCardWidget));
      final pillCenter = tester.getCenter(pill);
      expect(pillCenter.dy, closeTo(cardRect.center.dy, 2));
      expect(tester.takeException(), isNull);
    });
  }
}
