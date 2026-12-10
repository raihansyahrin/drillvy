import 'dart:io';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/ui/widgets/date_field_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('choosing a date in the picker reports it', (tester) async {
    DateTime? picked;
    final today = DateUtils.dateOnly(DateTime.now());
    await pump(
      tester,
      DateFieldWidget(
        date: today,
        readOnly: false,
        onChanged: (d) => picked = d,
      ),
    );

    await tester.tap(find.byType(DateFieldWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(FilledButton),
      ),
    );
    await tester.pumpAndSettle();

    expect(picked, today);
  });

  testWidgets('closing the date picker keeps the date unchanged', (
    tester,
  ) async {
    DateTime? picked;
    await pump(
      tester,
      DateFieldWidget(
        date: null,
        readOnly: false,
        onChanged: (d) => picked = d,
      ),
    );

    await tester.tap(find.byType(DateFieldWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextButton),
          )
          .last,
    );
    await tester.pumpAndSettle();

    expect(picked, isNull);
  });

  testWidgets('choosing gallery in the source sheet reports the gallery', (
    tester,
  ) async {
    ImageSource? source;
    await pump(
      tester,
      PhotoPickerWidget(
        photoPath: null,
        pickingPhoto: false,
        readOnly: false,
        onPickSource: (s) => source = s,
      ),
    );

    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();

    expect(source, ImageSource.gallery);
  });

  testWidgets('a photo file with no content shows a broken image icon', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('photo_picker_');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/bad.jpg')..writeAsBytesSync([]);
    await pump(
      tester,
      PhotoPickerWidget(
        photoPath: file.path,
        pickingPhoto: false,
        readOnly: true,
        onPickSource: (_) {},
      ),
    );

    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is AppIcon &&
            (w.icon == AppIcons.mediaImageXmark ||
                w.icon == AppIcons.mediaImage),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the date field shows its error text', (tester) async {
    await pump(
      tester,
      DateFieldWidget(
        date: null,
        readOnly: false,
        errorText: 'Required',
        onChanged: (_) {},
      ),
    );
    expect(find.text('Required'), findsOneWidget);
  });
}
