import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:drillvy/features/drilling/ui/widgets/activity_filter_sheet.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 1: "Urutkan" (sort) section in the filter sheet.
// Law: Default keeps the current order; Complete first / Not Complete first
// are stable; items with a null workStatus go last; sort counts as an active
// filter and Reset clears it.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockImageService extends Mock implements ImageService {}

DrillingActivityModel _item({
  required int id,
  required WorkStatus? workStatus,
}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: DateTime(2026, 12, 8),
    workStatus: workStatus,
    photoPath: null,
    accelerometer: null,
    gyroscope: null,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );
}

void main() {
  group('sort by work status (cubit)', () {
    late _MockDrillingRepository repo;
    late _MockImageService images;
    late StreamController<List<DrillingActivityModel>> drafts;
    late ActivityListCubit cubit;

    // Stored order: complete, not complete, null, complete.
    final items = [
      _item(id: 1, workStatus: WorkStatus.complete),
      _item(id: 2, workStatus: WorkStatus.notComplete),
      _item(id: 3, workStatus: null),
      _item(id: 4, workStatus: WorkStatus.complete),
    ];

    setUp(() async {
      repo = _MockDrillingRepository();
      images = _MockImageService();
      drafts = StreamController<List<DrillingActivityModel>>.broadcast();
      when(
        () => repo.watchByStatus(RecordStatus.draft),
      ).thenAnswer((_) => drafts.stream);
      cubit = ActivityListCubit(repo, images, RecordStatus.draft)..start();
      drafts.add(items);
      await Future<void>.delayed(Duration.zero);
    });

    tearDown(() async {
      await cubit.close();
      await drafts.close();
    });

    List<int> visibleIds() => cubit.state.visible.map((e) => e.id).toList();

    test('Default keeps the stored order', () {
      cubit.setFilter(const ActivityListFilter());
      expect(visibleIds(), [1, 2, 3, 4]);
    });

    test('Complete first keeps order inside each group and puts null last', () {
      cubit.setFilter(const ActivityListFilter(sort: ListSort.completeFirst));
      expect(visibleIds(), [1, 4, 2, 3]);
    });

    test(
      'Not Complete first keeps order inside each group and puts null last',
      () {
        cubit.setFilter(
          const ActivityListFilter(sort: ListSort.notCompleteFirst),
        );
        expect(visibleIds(), [2, 1, 4, 3]);
      },
    );

    test('Oldest orders by updatedAt ascending, ties keep stored order', () {
      cubit.setFilter(const ActivityListFilter(sort: ListSort.oldest));
      expect(visibleIds(), [1, 2, 3, 4]);
    });

    test('sort combines with the status filter', () {
      cubit.setFilter(
        const ActivityListFilter(
          status: StatusFilter.complete,
          sort: ListSort.notCompleteFirst,
        ),
      );
      expect(visibleIds(), [1, 4]);
    });

    test('a sort alone counts as an active filter', () {
      expect(const ActivityListFilter().isActive, isFalse);
      expect(
        const ActivityListFilter(sort: ListSort.completeFirst).isActive,
        isTrue,
      );
      expect(const ActivityListFilter(sort: ListSort.newest).isActive, isFalse);
    });
  });

  group('sort section (filter sheet)', () {
    testWidgets('shows three sort chips and Reset clears the sort', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      ActivityListFilter? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showActivityFilterSheet(
                    context,
                    ActivityListFilter.none,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Sort'), findsOneWidget);
      expect(find.text('Newest'), findsOneWidget);
      expect(find.text('Oldest'), findsOneWidget);
      expect(find.text('Hole ID A-Z'), findsOneWidget);
      expect(find.text('Status: Complete'), findsOneWidget);
      expect(find.text('Status: Not Complete'), findsOneWidget);

      await tester.tap(find.text('Status: Complete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.sort, ListSort.newest);
      expect(result!.isActive, isFalse);
    });

    testWidgets('Apply returns the chosen sort', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      ActivityListFilter? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showActivityFilterSheet(
                    context,
                    ActivityListFilter.none,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Status: Not Complete'));
      await tester.tap(find.text('Status: Not Complete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(result!.sort, ListSort.notCompleteFirst);
      expect(result!.isActive, isTrue);
    });
  });

  group('Hole ID A-Z (natural order)', () {
    test(
      'DH-2 before DH-10, case-insensitive, ties by updatedAt DESC',
      () async {
        final repo = _MockDrillingRepository();
        final images = _MockImageService();
        final drafts =
            StreamController<List<DrillingActivityModel>>.broadcast();
        when(
          () => repo.watchByStatus(RecordStatus.draft),
        ).thenAnswer((_) => drafts.stream);
        final cubit = ActivityListCubit(repo, images, RecordStatus.draft)
          ..start();
        DrillingActivityModel mk(int id, String hole, int hour) {
          final t = DateTime(2026, 12, 8, hour);
          return DrillingActivityModel(
            id: id,
            uuid: 'u$id',
            holeId: hole,
            activityDate: DateTime(2026, 12, 8),
            workStatus: WorkStatus.complete,
            photoPath: null,
            accelerometer: null,
            gyroscope: null,
            recordStatus: RecordStatus.draft,
            createdAt: t,
            updatedAt: t,
            submittedAt: null,
          );
        }

        drafts.add([
          mk(1, 'DH-10', 9),
          mk(2, 'dh-2', 10),
          mk(3, 'DH-2', 12),
          mk(4, 'DH-1', 8),
        ]);
        await Future<void>.delayed(Duration.zero);
        cubit.setFilter(const ActivityListFilter(sort: ListSort.holeIdAsc));
        expect(cubit.state.visible.map((e) => e.id).toList(), [4, 3, 2, 1]);
        await cubit.close();
        await drafts.close();
      },
    );
  });
}
