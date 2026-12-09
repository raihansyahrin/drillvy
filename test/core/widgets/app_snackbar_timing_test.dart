import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 13: snackbar timing, dismissal and position.
// Law (R7-9): the banner slides in from the TOP as a rounded rectangle.
// Info lasts 3 s, undo (with action) lasts 4 s, both dismiss on swipe up.

void main() {
  Future<void> pumpHost(
    WidgetTester tester, {
    required void Function(BuildContext) onTap,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          floatingActionButton: SizedBox(
            width: 60,
            height: 60,
            child: FloatingActionButton(
              key: const Key('fab'),
              onPressed: () {},
              child: const Icon(Icons.add),
            ),
          ),
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => onTap(context),
                child: const Text('show'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final bannerFinder = find.byKey(const Key('app_snackbar'));

  // First pump builds the banner, the second runs its 220 ms slide-in.
  Future<void> tapShow(WidgetTester tester) async {
    await tester.tap(find.text('show'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('info banner lasts 3 s', (tester) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tapShow(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Draf disimpan'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Draf disimpan'), findsNothing);
  });

  testWidgets('undo banner lasts 4 s and runs its action', (tester) async {
    var undone = 0;
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(
        c,
        message: 'Draf dihapus',
        actionLabel: 'Urungkan',
        onAction: () => undone++,
      ),
    );
    await tapShow(tester);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Draf dihapus'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Draf dihapus'), findsNothing);

    await tapShow(tester);
    await tester.tap(find.text('Urungkan'));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Draf dihapus'), findsNothing);
  });

  testWidgets('banner dismisses on swipe up', (tester) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tapShow(tester);
    await tester.drag(bannerFinder, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(bannerFinder, findsNothing);
  });

  testWidgets('banner sits at the top, rounded, and does not cover the FAB', (
    tester,
  ) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tapShow(tester);

    final bar = tester.getRect(bannerFinder);
    final fab = tester.getRect(find.byKey(const Key('fab')));
    expect(bar.top, lessThan(80));
    expect(bar.bottom, lessThan(fab.top));
    final shape =
        tester
                .widget<Material>(
                  find.descendant(
                    of: bannerFinder,
                    matching: find.byType(Material),
                  ),
                )
                .shape
            as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(16));
  });
}
