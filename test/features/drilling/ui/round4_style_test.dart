import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_bottom_sheet.dart';
import 'package:drillvy/core/widgets/app_dialog.dart';
import 'package:drillvy/core/widgets/app_button.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 4 look: C10 tappable Tanggal / Status fields, C11 warm sheet surface,
// C16 dialog actions are filled buttons and destructive is red, not orange.

Future<void> _pumpIn(
  WidgetTester tester,
  Widget home, {
  Brightness brightness = Brightness.dark,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      locale: const Locale('id'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: home)),
    ),
  );
  await tester.pumpAndSettle();
}

double _luminance(Color c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

Color _fieldFill(WidgetTester tester, Type owner) {
  final boxes = tester
      .widgetList<DecoratedBox>(
        find.descendant(
          of: find.byType(owner),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((b) => b.decoration)
      .whereType<BoxDecoration>()
      .where((d) => d.color != null);
  expect(boxes, isNotEmpty, reason: 'no filled box inside $owner');
  return boxes.first.color!;
}

void main() {
  testWidgets(
    'Tanggal field is a lighter fill than the card with a calendar in accent',
    (tester) async {
      await _pumpIn(
        tester,
        DateFieldWidget(
          date: DateTime(2026, 12, 8),
          readOnly: false,
          onChanged: (_) {},
        ),
      );
      final tokens = AppTokens.dark;
      final fill = _fieldFill(tester, DateFieldWidget);
      expect(_luminance(fill), greaterThan(_luminance(tokens.surfaceRaised)));

      final icon = tester.widget<AppIcon>(
        find
            .descendant(
              of: find.byType(DateFieldWidget),
              matching: find.byType(AppIcon),
            )
            .last,
      );
      expect(icon.icon, AppIcons.calendar);
      expect(icon.color, tokens.primary);
    },
  );

  testWidgets('Status field is a lighter fill with a chevron in accent', (
    tester,
  ) async {
    await _pumpIn(
      tester,
      WorkStatusDropdownWidget(
        value: WorkStatus.complete,
        readOnly: false,
        onChanged: (_) {},
      ),
    );
    final tokens = AppTokens.dark;
    final fill = _fieldFill(tester, WorkStatusDropdownWidget);
    expect(_luminance(fill), greaterThan(_luminance(tokens.surfaceRaised)));

    final icon = tester.widget<AppIcon>(
      find
          .descendant(
            of: find.byType(WorkStatusDropdownWidget),
            matching: find.byType(AppIcon),
          )
          .last,
    );
    expect(icon.icon, AppIcons.navArrowDown);
    expect(icon.color, tokens.primary);
  });

  testWidgets('bottom sheet surface carries the warm orange top glow', (
    tester,
  ) async {
    await _pumpIn(tester, const AppBottomSheet(child: Text('sheet body')));
    final gradients = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(AppBottomSheet),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<Gradient>();
    expect(gradients, isNotEmpty);

    final colors = gradients.expand((g) => g.colors);
    expect(
      colors.any((c) => c.a > 0 && c.r > 0.8 && c.g < 0.5 && c.r > c.b),
      isTrue,
    );
  });

  testWidgets('dialog actions are filled full-width buttons, no text buttons', (
    tester,
  ) async {
    await _pumpIn(
      tester,
      AppDialog(
        title: 'Hapus draf DH-07?',
        message: 'Draf ini akan dihapus.',
        actions: [
          AppButton(
            label: 'Terapkan',
            variant: AppButtonVariant.primary,
            fullWidth: true,
            onPressed: () {},
          ),
          AppButton(
            label: 'Hapus',
            variant: AppButtonVariant.destructive,
            fullWidth: true,
            onPressed: () {},
          ),
        ],
      ),
    );

    expect(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.byType(TextButton),
      ),
      findsNothing,
    );
    expect(
      find.ancestor(
        of: find.text('Terapkan'),
        matching: find.byType(FilledButton),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('Hapus'),
        matching: find.byType(FilledButton),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'destructive dialog action is solid red and differs from orange primary',
    (tester) async {
      await _pumpIn(
        tester,
        AppDialog(
          title: 'Hapus draf DH-07?',
          actions: [
            AppButton(
              label: 'Terapkan',
              variant: AppButtonVariant.primary,
              fullWidth: true,
              onPressed: () {},
            ),
            AppButton(
              label: 'Hapus',
              variant: AppButtonVariant.destructive,
              fullWidth: true,
              onPressed: () {},
            ),
          ],
        ),
      );

      Color bg(String label) {
        final button = tester.widget<FilledButton>(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(FilledButton),
          ),
        );
        return button.style!.backgroundColor!.resolve(<WidgetState>{})!;
      }

      final primary = bg('Terapkan');
      final destructive = bg('Hapus');
      expect(destructive, isNot(primary));
      expect(
        destructive.r > 0.8 && destructive.g < 0.35,
        isTrue,
        reason: 'destructive must be red, got $destructive',
      );
      expect(
        primary.r > 0.9 && primary.g > 0.2 && primary.b < 0.12,
        isTrue,
        reason: 'primary must stay orange, got $primary',
      );
    },
  );
}
