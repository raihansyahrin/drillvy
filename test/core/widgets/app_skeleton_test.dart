import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool disableAnimations = false}) => MaterialApp(
  theme: AppTheme.light(),
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, home) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: home!,
  ),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('pill, rows and a circle skeleton announce loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const AppSkeletonScope(
          child: Column(
            children: [
              AppSkeletonPill(),
              AppSkeletonRows(rowCount: 2),
              AppSkeleton(width: 40, height: 40, isCircle: true),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Loading'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('stops the shimmer when animations get disabled', (tester) async {
    const body = AppSkeletonScope(child: AppSkeleton(height: 16));
    await tester.pumpWidget(_app(body));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(_app(body, disableAnimations: true));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('pill and rows take custom sizes', (tester) async {
    final width = double.parse('30');
    final rows = int.parse('2');
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            AppSkeletonPill(width: width, height: 10),
            AppSkeletonRows(rowCount: rows),
          ],
        ),
      ),
    );
    expect(find.byType(AppSkeleton), findsNWidgets(3));
  });
}
