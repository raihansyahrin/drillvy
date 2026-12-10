import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/core/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'confirmation pill shows, ignores touches, disappears by itself',
    (tester) async {
      var taps = 0;
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Builder(
              builder: (c) {
                ctx = c;
                return Center(
                  child: ElevatedButton(
                    onPressed: () => taps++,
                    child: const Text('under'),
                  ),
                );
              },
            ),
          ),
        ),
      );
      AppSnackbar.showConfirmation(ctx, message: 'Draft saved');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Draft saved'), findsOneWidget);
      expect(find.byType(AppIcon), findsOneWidget);

      // Touches pass through the pill.
      await tester.tapAt(
        tester.getTopLeft(find.text('under')) + const Offset(2, 2),
      );
      expect(taps, 1);

      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      expect(find.text('Draft saved'), findsNothing);
    },
  );
}
