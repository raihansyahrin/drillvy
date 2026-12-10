import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/read_only_detail_body.dart';
import 'package:drillvy/features/drilling/ui/widgets/sensor_capture_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  testWidgets('read-only callbacks do nothing and the info sheet closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                ReadOnlyDetailBody(
                  draft: ActivityDraftModel.empty,
                  submittedAt: DateTime(2026, 12, 8, 9, 5),
                ),
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        showSubmittedInfoSheet(context, DateTime(2026, 12, 8)),
                    child: const Text('info'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    for (final card in tester.widgetList<SensorCaptureWidget>(
      find.byType(SensorCaptureWidget),
    )) {
      card.onCapture();
    }
    tester
        .widget<PhotoPickerWidget>(find.byType(PhotoPickerWidget))
        .onPickSource(ImageSource.gallery);

    await tester.tap(find.text('info'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text('Got it'), findsNothing);
  });
}
