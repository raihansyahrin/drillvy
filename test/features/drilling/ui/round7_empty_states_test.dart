import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 7: missing values in the read-only detail show a muted empty state
// instead of a blank field. Law: a null or empty field shows its emptyX copy.

void main() {
  Future<void> pumpDetail(WidgetTester tester, ActivityDraftModel draft) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReadOnlyDetailBody(
              draft: draft,
              isSubmitted: false,
              timestamp: null,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('missing work status shows the status empty state', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      ActivityDraftModel(holeId: 'BH-07', activityDate: DateTime(2026, 12, 9)),
    );

    expect(find.text('No status yet'), findsOneWidget);
  });

  testWidgets('missing activity date shows the date empty state', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      const ActivityDraftModel(holeId: 'BH-07', workStatus: null),
    );

    expect(find.text('No date yet'), findsOneWidget);
    expect(find.text('–'), findsNothing);
  });

  testWidgets('empty hole ID shows the hole ID empty state', (tester) async {
    await pumpDetail(
      tester,
      ActivityDraftModel(activityDate: DateTime(2026, 12, 9)),
    );

    expect(find.text('No hole ID yet'), findsOneWidget);
  });

  testWidgets(
    'missing accelerometer and gyroscope keep the sensor empty state',
    (tester) async {
      await pumpDetail(
        tester,
        ActivityDraftModel(
          holeId: 'BH-07',
          activityDate: DateTime(2026, 12, 9),
          workStatus: WorkStatus.complete,
        ),
      );

      expect(find.text('Not captured yet'), findsNWidgets(2));
    },
  );
}
