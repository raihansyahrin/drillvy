import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_filter_sheet.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  Future<ActivityListFilter?> openAndRun(
    WidgetTester tester,
    Future<void> Function() interact,
  ) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ActivityListFilter? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showActivityFilterSheet(
              context,
              const ActivityListFilter(),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await interact();
    return result;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).first);
    await tester.pumpAndSettle();
  }

  testWidgets('every chip changes the applied filter', (tester) async {
    final result = await openAndRun(tester, () async {
      await tap(tester, 'Complete');
      await tap(tester, 'Not Complete');
      await tap(tester, 'Today');
      await tap(tester, '7 days');
      await tap(tester, '30 days');
      await tap(tester, 'Oldest');
      await tap(tester, 'Hole ID A-Z');
      await tap(tester, 'Status: Complete');
      await tap(tester, 'Status: Not Complete');
      await tap(tester, 'Newest');
      await tap(tester, 'Apply');
    });
    expect(result?.status, StatusFilter.notComplete);
    expect(result?.date, DateFilter.last30);
    expect(result?.sort, ListSort.newest);
  });

  testWidgets('"All" chips and Reset go back to the default filter', (
    tester,
  ) async {
    final result = await openAndRun(tester, () async {
      await tap(tester, 'Complete');
      await tap(tester, 'Today');
      await tap(tester, 'Oldest');
      await tap(tester, 'Reset');
      await tap(tester, 'Apply');
    });
    expect(result, const ActivityListFilter());
  });

  testWidgets('"All" chips clear a status and a date choice', (tester) async {
    final result = await openAndRun(tester, () async {
      await tap(tester, 'Complete');
      await tap(tester, 'Today');
      await tester.tap(find.text('All').first);
      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      await tap(tester, 'Apply');
    });
    expect(result?.status, StatusFilter.all);
    expect(result?.date, DateFilter.all);
  });

  testWidgets('picking a date keeps it in the applied filter', (tester) async {
    final result = await openAndRun(tester, () async {
      await tap(tester, 'Pick date');
      await tap(tester, 'Select');
      await tap(tester, 'Apply');
    });
    expect(result?.date, DateFilter.picked);
    expect(result?.pickedDate, isNotNull);
  });

  testWidgets('cancelling the date picker leaves the date unchanged', (
    tester,
  ) async {
    final result = await openAndRun(tester, () async {
      await tap(tester, 'Pick date');
      await tap(tester, 'Cancel');
      await tap(tester, 'Apply');
    });
    expect(result?.date, DateFilter.all);
  });
}
