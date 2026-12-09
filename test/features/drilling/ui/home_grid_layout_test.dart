import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_grid_card_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_pill_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

class _MockSensorService extends Mock implements SensorService {}

final _now = DateTime(2026, 12, 8, 10, 30);

DrillingActivityModel _draft({
  required int id,
  String holeId = 'DH-1',
  WorkStatus? workStatus = WorkStatus.complete,
  SensorReadingModel? accelerometer,
  SensorReadingModel? gyroscope,
}) => DrillingActivityModel(
  id: id,
  uuid: 'uuid-$id',
  holeId: holeId,
  activityDate: DateTime(2026, 12, 8),
  workStatus: workStatus,
  photoPath: null,
  accelerometer: accelerometer,
  gyroscope: gyroscope,
  recordStatus: RecordStatus.draft,
  createdAt: _now,
  updatedAt: _now,
  submittedAt: null,
);

SensorReadingModel _reading(double x, double y, double z) =>
    SensorReadingModel(x: x, y: y, z: z, stdDev: 0, capturedAt: _now);

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late _MockSensorService sensors;
  late StreamController<List<DrillingActivityModel>> drafts;
  late SettingsService settings;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    settings = SettingsService(SharedPreferencesAsync());
    repo = _MockDrillingRepository();
    images = _MockImageService();
    sensors = _MockSensorService();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    final submitted = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    when(
      () => repo.watchByStatus(RecordStatus.submitted),
    ).thenAnswer((_) => submitted.stream);
    addTearDown(() async {
      await drafts.close();
      await submitted.close();
    });
  });

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
          RepositoryProvider<SettingsService>.value(value: settings),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<DraftListCubit>(
              create: (_) => DraftListCubit(repo, images)..start(),
            ),
            BlocProvider<SubmittedListCubit>(
              create: (_) => SubmittedListCubit(repo, images)..start(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())],
            ),
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('toggle switches to the grid and saves the choice', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([_draft(id: 1), _draft(id: 2)]);
    await tester.pumpAndSettle();

    expect(find.byType(ActivityCardWidget), findsNWidgets(2));
    expect(find.byType(ActivityGridCardWidget), findsNothing);

    await tester.tap(find.bySemanticsLabel(en.showAsGrid));
    await tester.pumpAndSettle();

    expect(find.byType(ActivityGridCardWidget), findsNWidgets(2));
    expect(find.byType(ActivityCardWidget), findsNothing);
    expect(await settings.gridLayout(), isTrue);

    // A fresh home reads the saved choice and opens in the grid.
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHome(tester);
    drafts.add([_draft(id: 1), _draft(id: 2)]);
    await tester.pumpAndSettle();

    expect(find.byType(ActivityGridCardWidget), findsNWidgets(2));
  });

  testWidgets('grid card shows hole id, status pill, sensor previews and the '
      'photo placeholder', (tester) async {
    await pumpHome(tester);
    drafts.add([
      _draft(
        id: 1,
        accelerometer: _reading(1, 2, 9.5),
        gyroscope: _reading(0.5, 0.5, 0.5),
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(en.showAsGrid));
    await tester.pumpAndSettle();

    final card = find.byType(ActivityGridCardWidget);
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('DH-1')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.bySemanticsLabel(RegExp(en.statusComplete)),
      ),
      findsWidgets,
    );
    expect(
      find.descendant(of: card, matching: find.text('1.0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('9.5')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('0.5')),
      findsNWidgets(3),
    );
    expect(
      find.descendant(of: card, matching: find.text(en.emptyPhoto)),
      findsOneWidget,
    );
  });

  testWidgets('grid and list cards use the same status pill widget', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([
      _draft(id: 1),
      _draft(id: 2, holeId: 'DH-2', workStatus: WorkStatus.notComplete),
    ]);
    await tester.pumpAndSettle();

    Iterable<WorkStatusPillWidget> pills() => tester
        .widgetList<WorkStatusPillWidget>(find.byType(WorkStatusPillWidget));
    final listStatuses = pills().map((p) => p.status).toList();
    expect(listStatuses, [WorkStatus.complete, WorkStatus.notComplete]);

    await tester.tap(find.bySemanticsLabel(en.showAsGrid));
    await tester.pumpAndSettle();

    final gridStatuses = pills().map((p) => p.status).toList();
    expect(gridStatuses, listStatuses);
    expect(find.byType(ActivityGridCardWidget), findsNWidgets(2));
  });

  testWidgets('layout toggle sits 12 dp left of the filter button', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([_draft(id: 1), _draft(id: 2)]);
    await tester.pumpAndSettle();

    final toggle = tester.getRect(find.bySemanticsLabel(en.showAsGrid));
    final filter = tester.getRect(find.bySemanticsLabel(en.filterButtonLabel));
    // Hit areas are 48 dp with a 4 dp gap. Visible 40 dp boxes sit centred
    // in them, so the visible gap is 4 + 4 + 4 = 12 dp.
    expect(filter.left - toggle.right, closeTo(4, 0.5));
    expect(toggle.width, closeTo(48, 0.5));
    expect(filter.width, closeTo(48, 0.5));
    final visibleGap = (filter.left + 4) - (toggle.right - 4);
    expect(visibleGap, closeTo(12, 0.5));
    expect(toggle.center.dy, closeTo(filter.center.dy, 0.5));
  });

  testWidgets('layout toggle is not shown when the list is empty', (
    tester,
  ) async {
    await pumpHome(tester);
    drafts.add([]);
    await tester.pumpAndSettle();

    expect(find.text(en.emptyOffline), findsOneWidget);
    expect(find.bySemanticsLabel(en.showAsGrid), findsNothing);
    expect(find.bySemanticsLabel(en.showAsList), findsNothing);
  });
}
