import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// Law: card uses AppDateFormat.date. Detail uses the longest form that fits.

void main() {
  final date = DateTime(2026, 12, 9);
  late final String expected;
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('id');
    expected = AppDateFormat.date(date, 'en');
  });

  final now = DateTime(2026, 12, 9, 10, 30);

  Future<void> pumpIn(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('card and detail show the same date string for one date', (
    tester,
  ) async {
    await pumpIn(
      tester,
      Column(
        children: [
          ActivityCardWidget(
            activity: DrillingActivityModel(
              id: 1,
              uuid: 'uuid-1',
              holeId: 'DH-1',
              activityDate: date,
              workStatus: WorkStatus.complete,
              photoPath: null,
              accelerometer: null,
              gyroscope: null,
              recordStatus: RecordStatus.draft,
              createdAt: now,
              updatedAt: now,
              submittedAt: null,
            ),
            onTap: () {},
          ),
          ReadOnlyDetailBody(
            draft: ActivityDraftModel(holeId: 'DH-1', activityDate: date),
          ),
        ],
      ),
    );

    // Owner decision (detail): one-line long form, see formatDetailDate.
    final detail = find.descendant(
      of: find.byType(ReadOnlyDetailBody),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Text &&
            RegExp(
              r'^(Wednesday, 9 December|Wednesday, 9 Dec|Wed, 9 Dec) 2026$',
            ).hasMatch(w.data ?? ''),
      ),
    );
    final card = find.descendant(
      of: find.byType(ActivityCardWidget),
      matching: find.text(expected),
    );
    expect(card, findsOneWidget);
    expect(detail, findsWidgets);
    expect(
      find.descendant(
        of: find.byType(ActivityCardWidget),
        matching: find.textContaining('December'),
      ),
      findsNothing,
    );
  });
}
