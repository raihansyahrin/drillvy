import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_date_header.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light(),
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('a disabled text button builds', (tester) async {
    await tester.pumpWidget(
      _app(
        const AppButton(
          label: 'Later',
          variant: AppButtonVariant.text,
          onPressed: null,
        ),
      ),
    );
    expect(find.text('Later'), findsOneWidget);
  });

  testWidgets('dragging off a card cancels the press and does not tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        Center(
          child: AppCard(onTap: () => taps++, child: const Text('card')),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('card')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 400));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('a dialog shows extra content between message and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const AppDialog(
          title: 'Title',
          message: 'Message',
          content: Text('extra content'),
          actions: [Text('act')],
        ),
      ),
    );
    expect(find.text('extra content'), findsOneWidget);
  });

  testWidgets('the date header repaints for a new theme and page width', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpWidget(
      _app(const ActivityDateHeader(label: 'Today'), theme: AppTheme.light()),
    );
    await tester.pumpWidget(
      _app(const ActivityDateHeader(label: 'Today'), theme: AppTheme.dark()),
    );
    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    // A tap runs hit testing through the backdrop, which ignores it.
    await tester.tap(find.byType(ActivityDateHeader), warnIfMissed: false);
    expect(find.byType(ActivityDateHeader), findsOneWidget);
  });
}
