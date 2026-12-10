import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/ui/widgets/hole_id_field_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// R7-11: Hole ID field has a full outline, neutral when idle, orange on focus.
void main() {
  testWidgets('outline is neutral idle and orange only when focused', (
    tester,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HoleIdFieldWidget(
            controller: TextEditingController(),
            focusNode: focus,
            readOnly: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    final tokens = AppTokens.dark;
    InputDecoration deco() =>
        tester.widget<TextField>(find.byType(TextField)).decoration!;

    expect(deco().enabledBorder, isA<OutlineInputBorder>());
    expect(deco().enabledBorder!.borderSide.color, tokens.border);
    expect(deco().enabledBorder!.borderSide.color, isNot(tokens.primary));
    expect(deco().focusedBorder!.borderSide.color, tokens.primary);
  });

  // R7-12: once the Hole ID has text, its border matches the Date and Status
  // tiles (AppFieldTile default, draftAccent at 40% alpha, 1 dp).
  testWidgets('empty uses the neutral border, filled uses the tile border', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HoleIdFieldWidget(
            controller: controller,
            focusNode: focus,
            readOnly: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    final tokens = AppTokens.dark;
    InputDecoration deco() =>
        tester.widget<TextField>(find.byType(TextField)).decoration!;

    expect(deco().enabledBorder!.borderSide.color, tokens.border);
    expect(deco().enabledBorder!.borderSide.width, 1);

    await tester.enterText(find.byType(TextField), 'DH-1');
    await tester.pump();
    expect(
      deco().enabledBorder!.borderSide.color,
      tokens.draftAccent.withValues(alpha: 0.4),
    );
    expect(deco().enabledBorder!.borderSide.width, 1);
  });
}
