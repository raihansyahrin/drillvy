import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/ui/widgets/delete_draft_button_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('every icon builds in plain and selected form', (tester) async {
    for (final selected in [false, true]) {
      await tester.pumpWidget(
        _app(
          Wrap(
            children: [
              for (final icon in AppIcons.values)
                AppIcon(icon, selected: selected, semanticLabel: icon.name),
            ],
          ),
        ),
      );
      expect(find.byType(AppIcon), findsNWidgets(AppIcons.values.length));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('delete draft button reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(DeleteDraftButtonWidget(onPressed: () => taps++)),
    );
    await tester.tap(find.byType(IconButton));
    expect(taps, 1);
    expect(find.byTooltip('Delete draft'), findsOneWidget);
  });
}
