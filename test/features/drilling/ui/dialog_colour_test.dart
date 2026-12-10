import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/discard_dialog_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/duplicate_dialog_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 11: no pink text on dialogs or buttons.
// Law: no Text in a dialog resolves to the pink danger colour 0xFFFFB4AB,
// and a filled primary button (background tokens.primary) has black text.

const _pink = Color(0xFFFFB4AB);
const _black = Color(0xFF000000);

void main() {
  final duplicate = DrillingActivityModel(
    id: 3,
    uuid: 'uuid-3',
    holeId: 'DH-07',
    activityDate: DateTime(2026, 12, 8),
    workStatus: WorkStatus.complete,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: DateTime(2026, 12, 8),
    updatedAt: DateTime(2026, 12, 8),
    submittedAt: null,
  );

  Future<void> pumpIn(
    WidgetTester tester,
    Brightness brightness,
    Widget child,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: brightness == Brightness.dark
            ? AppTheme.dark()
            : AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Own style colour first, then the inherited default text colour.
  Color resolvedColor(WidgetTester tester, Finder finder) {
    final text = tester.widget<Text>(finder);
    if (text.style?.color != null) return text.style!.color!;
    return DefaultTextStyle.of(tester.element(finder)).style.color ?? _black;
  }

  for (final brightness in Brightness.values) {
    final mode = brightness.name;

    testWidgets('discard dialog text is never pink ($mode)', (tester) async {
      await pumpIn(
        tester,
        brightness,
        const DiscardDialogWidget(hasHoleId: true),
      );
      final dialog = find.byType(AppDialog);
      expect(dialog, findsOneWidget);
      for (final text in tester.widgetList<Text>(
        find.descendant(of: dialog, matching: find.byType(Text)),
      )) {
        expect(
          resolvedColor(tester, find.byWidget(text)),
          isNot(_pink),
          reason: 'discard text "${text.data}"',
        );
      }
    });

    testWidgets('duplicate dialog text is never pink ($mode)', (tester) async {
      await pumpIn(
        tester,
        brightness,
        DuplicateDialogWidget(
          duplicate: duplicate,
          onOpenExisting: () {},
          onSaveAnyway: () {},
        ),
      );
      final dialog = find.byType(AppDialog);
      expect(dialog, findsOneWidget);
      for (final text in tester.widgetList<Text>(
        find.descendant(of: dialog, matching: find.byType(Text)),
      )) {
        expect(
          resolvedColor(tester, find.byWidget(text)),
          isNot(_pink),
          reason: 'duplicate text "${text.data}"',
        );
      }
    });

    testWidgets('filled primary button has black text ($mode)', (tester) async {
      await pumpIn(
        tester,
        brightness,
        Center(
          child: AppButton(label: 'Simpan', onPressed: () {}),
        ),
      );
      expect(resolvedColor(tester, find.text('Simpan')), _black);
    });
  }
}
