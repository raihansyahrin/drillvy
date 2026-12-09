import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 13: snackbar timing, dismissal and position.
// Law: info snackbars last 3 s; the undo snackbar (with action) lasts 4 s;
// both dismiss on horizontal swipe, no close icon; they sit above the FAB.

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

  SnackBar snackBar(WidgetTester tester) =>
      tester.widget<SnackBar>(find.byType(SnackBar));

  testWidgets('info snackbar lasts 3 s', (tester) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tester.tap(find.text('show'));
    await tester.pump();

    expect(snackBar(tester).duration, const Duration(seconds: 3));
  });

  testWidgets('undo snackbar lasts 4 s and is gone after 5 s', (tester) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(
        c,
        message: 'Draf dihapus',
        actionLabel: 'Urungkan',
        onAction: () {},
      ),
    );
    await tester.tap(find.text('show'));
    await tester.pump();

    expect(snackBar(tester).duration, const Duration(seconds: 4));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Draf dihapus'), findsNothing);
  });

  testWidgets('snackbar has no close icon and dismisses on horizontal swipe', (
    tester,
  ) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tester.tap(find.text('show'));
    await tester.pump();

    expect(snackBar(tester).showCloseIcon ?? false, isFalse);
    expect(snackBar(tester).dismissDirection, DismissDirection.horizontal);
  });

  testWidgets('snackbar sits above the FAB and does not cover it', (
    tester,
  ) async {
    await pumpHost(
      tester,
      onTap: (c) => AppSnackbar.show(c, message: 'Draf disimpan'),
    );
    await tester.tap(find.text('show'));
    await tester.pumpAndSettle();

    final bar = tester.getRect(find.byType(SnackBar));
    final fab = tester.getRect(find.byKey(const Key('fab')));
    expect(bar.bottom, lessThanOrEqualTo(fab.top));
  });
}
