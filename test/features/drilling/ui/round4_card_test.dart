import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_icon.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/delete_draft_button_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 4 card rules: A3 date text, A4 no delete on the card face and a
// centered, never-ellipsized status pill, A5 thumbnail (cached) + chevron.

DrillingActivityModel _draft({
  WorkStatus? status = WorkStatus.complete,
  String? photoPath,
}) => DrillingActivityModel(
  id: 1,
  uuid: 'u',
  holeId: 'DH-107',
  activityDate: DateTime(2026, 12, 8),
  workStatus: status,
  photoPath: photoPath,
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
  Size size = const Size(360, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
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
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ActivityCardWidget(
            activity: activity,
            onTap: () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('date reads weekday, day, short month and year in id', (
    tester,
  ) async {
    await _pump(tester, _draft(), locale: const Locale('id'));
    expect(find.text('Sel, 8 Des 2026'), findsOneWidget);
  });

  testWidgets('date reads weekday, day, short month and year in en', (
    tester,
  ) async {
    await _pump(tester, _draft());
    expect(find.text('Tue, 8 Dec 2026'), findsOneWidget);
  });

  testWidgets('card face has no delete button', (tester) async {
    await _pump(tester, _draft());
    expect(find.byType(DeleteDraftButtonWidget), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is AppIcon && w.icon == AppIcons.trash,
      ),
      findsNothing,
    );
  });

  testWidgets(
    'status pill is vertically centered on the right and never ellipsized',
    (tester) async {
      await _pump(tester, _draft(status: WorkStatus.notComplete));
      final l10n = AppLocalizations.of(
        tester.element(find.byType(ActivityCardWidget)),
      );
      final pill = find.text(l10n.statusNotComplete);
      expect(pill, findsOneWidget);

      final card = tester.getRect(find.byType(ActivityCardWidget));
      final pillRect = tester.getRect(pill);
      expect((pillRect.center.dy - card.center.dy).abs(), lessThan(4));
      expect(pillRect.center.dx, greaterThan(card.center.dx));

      final text = tester.widget<Text>(pill);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('card shows a 56 dp thumbnail decoded at 112 px from photo', (
    tester,
  ) async {
    await _pump(
      tester,
      _draft(photoPath: '/nonexistent/round4-thumb.jpg'),
    );
    final thumb = find.descendant(
      of: find.byType(ActivityCardWidget),
      matching: find.byType(Image),
    );
    expect(thumb, findsOneWidget);
    expect(tester.getSize(thumb), const Size(56, 56));
    final image = tester.widget<Image>(thumb).image;
    expect(image, isA<ResizeImage>());
    expect((image as ResizeImage).width, 112);
    expect(tester.widget<Image>(thumb).gaplessPlayback, isTrue);
  });

  testWidgets('card shows a chevron at the far right edge', (tester) async {
    await _pump(tester, _draft());
    final chevron = find.byWidgetPredicate(
      (w) => w is AppIcon && w.icon == AppIcons.navArrowRight,
    );
    expect(chevron, findsOneWidget);
    final card = tester.getRect(find.byType(ActivityCardWidget));
    expect(tester.getCenter(chevron).dx, greaterThan(card.right - 48));
  });

  testWidgets('nothing overflows at 360 dp and 200% text', (tester) async {
    await _pump(
      tester,
      _draft(status: WorkStatus.notComplete),
      textScale: 2,
      locale: const Locale('id'),
    );
    expect(tester.takeException(), isNull);
  });
}
