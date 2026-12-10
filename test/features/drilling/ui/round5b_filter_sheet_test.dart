import 'dart:io';

import 'package:flutter/services.dart';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_bottom_sheet.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_filter_sheet.dart';
import 'package:drillvy/features/drilling/ui/widgets/app_date_picker_sheet.dart';
import 'package:drillvy/features/drilling/ui/widgets/offline_notice_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// Round 5b item 32: Filter & Sort sheet compact pills, orange border on active,
// pinned header with Close button in AppBottomSheet, always closable.

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('id');
    final loader = FontLoader('PlusJakartaSans')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/PlusJakartaSans-Regular.ttf').readAsBytesSync(),
          ),
        ),
      )
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/PlusJakartaSans-Medium.ttf').readAsBytesSync(),
          ),
        ),
      )
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('assets/fonts/PlusJakartaSans-Bold.ttf').readAsBytesSync(),
          ),
        ),
      );
    await loader.load();
  });

  Widget host({
    required WidgetBuilder child,
    Size size = const Size(360, 640),
    double textScale = 1.0,
    Locale locale = const Locale('en'),
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: AppTheme.dark(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: child),
      ),
    );
  }

  testWidgets('chips are compact (not full width), fit 360x640 without scroll, '
      'and active pill has orange border on fieldFill', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      host(
        child: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showActivityFilterSheet(context, ActivityListFilter.none),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final sheet = find.byType(AppBottomSheet);
    final sheetWidth = tester.getSize(sheet).width;

    // Compact chips: short labels are < half the sheet width, longer ones still
    // intrinsic (well below full width).
    for (final label in ['Complete', 'Today', 'Newest', 'Oldest']) {
      final chip = find.ancestor(
        of: find.text(label),
        matching: find.byType(GestureDetector),
      );
      expect(tester.getSize(chip).width, lessThan(sheetWidth / 2));
    }
    final incompleteChip = find.ancestor(
      of: find.text('Not Complete'),
      matching: find.byType(GestureDetector),
    );
    expect(tester.getSize(incompleteChip).width, lessThan(sheetWidth - 80));

    // Fits without scrolling at 360x640, textScale 1.0.
    final scroll = tester.state<ScrollableState>(
      find.descendant(of: sheet, matching: find.byType(Scrollable)),
    );
    expect(scroll.position.maxScrollExtent, 0);

    // Active chip ('Newest') has primary border on fieldFill, inactive ('Oldest')
    // has transparent border on fieldFill.
    final tokens = tester.element(sheet).tokens;
    BoxDecoration chipDecoration(String label) {
      final dec = find.descendant(
        of: find.ancestor(
          of: find.text(label),
          matching: find.byType(GestureDetector),
        ),
        matching: find.byType(DecoratedBox),
      );
      return tester.widget<DecoratedBox>(dec.first).decoration as BoxDecoration;
    }

    final activeDec = chipDecoration('Newest');
    expect(activeDec.color, tokens.fieldFill);
    expect((activeDec.border! as Border).top.color, tokens.primary);
    expect((activeDec.border! as Border).top.width, 1.5);

    final inactiveDec = chipDecoration('Oldest');
    expect(inactiveDec.color, tokens.fieldFill);
    expect((inactiveDec.border! as Border).top.color.a, 0);
  });

  testWidgets('pinned close button stays visible after scrolling and closes '
      'the sheet', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      host(
        textScale: 2.0,
        child: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showActivityFilterSheet(context, ActivityListFilter.none),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    final sheet = find.byType(AppBottomSheet);
    final scroll = find.descendant(
      of: sheet,
      matching: find.byType(Scrollable),
    );
    await tester.drag(scroll, const Offset(0, -400));
    await tester.pumpAndSettle();

    final closeBtn = find.bySemanticsLabel('Close');
    expect(closeBtn, findsOneWidget);
    expect(tester.getSize(closeBtn).height, greaterThanOrEqualTo(56));
    expect(
      find.descendant(
        of: closeBtn,
        matching: find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.xmark,
        ),
      ),
      findsOneWidget,
    );

    await tester.tap(closeBtn);
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('tapping barrier closes the filter sheet', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      host(
        child: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showActivityFilterSheet(context, ActivityListFilter.none),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsOneWidget);

    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('dragging the pinned header down closes the filter sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      host(
        child: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                showActivityFilterSheet(context, ActivityListFilter.none),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsOneWidget);

    await tester.drag(find.text('Filter & Sort'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('other showAppSheet users keep their titles', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      host(
        child: (context) => Scaffold(
          body: Column(
            children: [
              const OfflineNoticeWidget(),
              WorkStatusDropdownWidget(
                value: WorkStatus.complete,
                readOnly: false,
                onChanged: (_) {},
              ),
              TextButton(
                onPressed: () => AppDatePickerSheet.show(
                  context,
                  initialDate: DateTime(2026, 12, 9),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2026, 12, 9),
                ),
                child: const Text('date'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(OfflineNoticeWidget));
    await tester.pumpAndSettle();
    expect(find.text('Saved on device'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(WorkStatusDropdownWidget));
    await tester.pumpAndSettle();
    expect(find.text('Status'), findsAtLeastNWidgets(1));
    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('date'));
    await tester.pumpAndSettle();
    expect(find.text('Select date'), findsOneWidget);
  });

  test('app_en.arb contains no Indonesian " dulu" string', () {
    final text = File('lib/l10n/app_en.arb').readAsStringSync();
    expect(text, isNot(contains(' dulu')));
  });
}
