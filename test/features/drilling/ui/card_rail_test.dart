import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drillvy/core/widgets/app_icon.dart';

DrillingActivityModel _draft(WorkStatus? status) => DrillingActivityModel(
  id: 1,
  uuid: 'u',
  holeId: 'DH-106',
  activityDate: DateTime(2026, 12, 7),
  workStatus: status,
  photoPath: null,
  accelerometer: null,
  gyroscope: null,
  recordStatus: RecordStatus.draft,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  submittedAt: null,
);

Future<void> _pump(
  WidgetTester tester,
  DrillingActivityModel activity, {
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ActivityCardWidget(
          activity: activity,
          onTap: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'pill text is never truncated and nothing overflows at 320 dp, 200% text',
    (tester) async {
      await _pump(
        tester,
        _draft(WorkStatus.notComplete),
        textScale: 2,
        locale: const Locale('id'),
      );
      expect(tester.takeException(), isNull);

      final pillText = tester.widget<Text>(
        find.text(
          AppLocalizations.of(
            tester.element(find.byType(Scaffold)),
          ).statusNotComplete,
        ),
      );
      expect(pillText.overflow, isNot(TextOverflow.ellipsis));
      expect(pillText.maxLines, isNull);
    },
  );

  testWidgets(
    'chevron centre x is identical for Complete, Not Complete and no status',
    (tester) async {
      final xs = <double>[];
      for (final status in [
        WorkStatus.complete,
        WorkStatus.notComplete,
        null,
      ]) {
        await _pump(tester, _draft(status));
        final center = tester.getCenter(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.navArrowRight,
          ),
        );
        xs.add(center.dx);
      }
      expect(xs[0], closeTo(xs[1], 1));
      expect(xs[0], closeTo(xs[2], 1));
    },
  );
}
