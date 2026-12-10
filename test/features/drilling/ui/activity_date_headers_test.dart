import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_date_header.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_list_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

final _now = DateTime.now();
final _today = DateTime(_now.year, _now.month, _now.day);

DrillingActivityModel _activity(int id, DateTime day, {String? hole}) {
  final stamp = DateTime(2026, 12, 1);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: hole ?? 'DH-$id',
    activityDate: day,
    workStatus: WorkStatus.complete,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: stamp,
    updatedAt: stamp,
    submittedAt: null,
  );
}

// Newest first: 1 today, 2-21 three days ago, 22-41 fifteen days ago,
// 42-44 about three months ago (own month group).
List<DrillingActivityModel> _sample() => [
  _activity(1, _today),
  for (var i = 2; i <= 21; i++)
    _activity(i, _today.subtract(const Duration(days: 3))),
  for (var i = 22; i <= 41; i++)
    _activity(i, _today.subtract(const Duration(days: 15))),
  for (var i = 42; i <= 44; i++)
    _activity(i, _today.subtract(const Duration(days: 90))),
];

void main() {
  late _MockDrillingRepository repo;
  late _MockImageService images;
  late StreamController<List<DrillingActivityModel>> drafts;

  setUpAll(() async {
    await initializeDateFormatting('id');
    registerFallbackValue(_activity(0, _today));
  });

  setUp(() {
    repo = _MockDrillingRepository();
    images = _MockImageService();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
  });

  tearDown(() async {
    await drafts.close();
  });

  Future<void> pumpList(
    WidgetTester tester, {
    String locale = 'en',
    bool gridView = false,
    ListSort sort = ListSort.newest,
    double width = 390,
    double height = 800,
    double textScale = 1.0,
    List<DrillingActivityModel>? items,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, height));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final cubit = ActivityListCubit(repo, images, RecordStatus.draft)..start();
    addTearDown(cubit.close);
    drafts.add(items ?? _sample());
    await tester.pump();
    cubit.setFilter(ActivityListFilter(sort: sort));

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: ActivityListWidget(
                status: RecordStatus.draft,
                gridView: gridView,
                onToggleLayout: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('newest sort shows headers in English', (tester) async {
    await pumpList(tester, height: 6000);

    expect(find.byType(ActivityDateHeader), findsNWidgets(4));
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('LAST 7 DAYS'), findsOneWidget);
    expect(find.text('LAST 30 DAYS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('headers are in Indonesian for the id locale', (tester) async {
    await pumpList(tester, locale: 'id', height: 6000);

    expect(find.text('HARI INI'), findsOneWidget);
    expect(find.text('7 HARI TERAKHIR'), findsOneWidget);
    expect(find.text('30 HARI TERAKHIR'), findsOneWidget);
    final month = DateFormat.yMMMM(
      'id',
    ).format(_today.subtract(const Duration(days: 90)));
    expect(find.text(month.toUpperCase()), findsOneWidget);
  });

  testWidgets('oldest sort shows headers in reverse order', (tester) async {
    await pumpList(tester, sort: ListSort.oldest, height: 6000);

    final headers = find.byType(ActivityDateHeader);
    expect(headers, findsNWidgets(4));
    expect(
      tester.getTopLeft(find.text('TODAY')).dy,
      greaterThan(tester.getTopLeft(find.text('LAST 30 DAYS')).dy),
    );
  });

  testWidgets('hole id sort shows no headers', (tester) async {
    await pumpList(tester, sort: ListSort.holeIdAsc);

    expect(find.byType(ActivityDateHeader), findsNothing);
    expect(find.text('TODAY'), findsNothing);
  });

  testWidgets('grid mode shows headers', (tester) async {
    await pumpList(tester, gridView: true, height: 14000);

    expect(find.byType(ActivityDateHeader), findsNWidgets(4));
    expect(find.text('LAST 7 DAYS'), findsOneWidget);
  });

  testWidgets('pinned header sticks to the list top while its group scrolls', (
    tester,
  ) async {
    await pumpList(tester);
    final listTop = tester.getTopLeft(find.byType(CustomScrollView)).dy;

    // Past the Today group and the start of the 7-day group.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(find.widgetWithText(ActivityDateHeader, 'LAST 7 DAYS'))
          .dy,
      listTop,
    );

    // Deep in the 30-day group: its header now pins at the top.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2600));
    await tester.pumpAndSettle();
    expect(
      tester
          .getTopLeft(find.widgetWithText(ActivityDateHeader, 'LAST 30 DAYS'))
          .dy,
      listTop,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow at 320 dp with 200% text', (tester) async {
    await pumpList(tester, width: 320, textScale: 2);

    expect(tester.takeException(), isNull);
    expect(find.text('LAST 7 DAYS'), findsOneWidget);
  });
}
