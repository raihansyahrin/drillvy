import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('concurrent duplicate submit creates one row', () async {
    final db = AppDatabase(NativeDatabase.memory());
    var nextUuid = 0;
    final repo = DrillingRepository(db, newUuid: () => 'uuid-${++nextUuid}');
    try {
      final draft = ActivityDraftModel(
        holeId: 'DH-1',
        activityDate: DateTime(2026, 12, 8),
      );
      final results = await Future.wait([
        repo.submit(draft),
        repo.submit(draft),
      ]);
      expect(results[0], same(results[1]));
      final count = await db
          .customSelect('SELECT COUNT(*) AS n FROM drilling_activities')
          .getSingle();
      expect(count.read<int>('n'), 1);
    } finally {
      await db.close();
    }
  });

  test('equal new drafts remain separate concurrent submissions', () async {
    final db = AppDatabase(NativeDatabase.memory());
    var nextUuid = 0;
    final repo = DrillingRepository(db, newUuid: () => 'uuid-${++nextUuid}');
    try {
      final first = ActivityDraftModel(
        holeId: 'DH-1',
        activityDate: DateTime(2026, 12, 8),
      );
      final second = ActivityDraftModel(
        holeId: 'DH-1',
        activityDate: DateTime(2026, 12, 8),
      );
      expect(first, second);
      expect(identical(first, second), isFalse);
      final results = await Future.wait([
        repo.submit(first),
        repo.submit(second),
      ]);
      expect(results[0], isA<DataSuccess<int>>());
      expect(results[1], isA<DataSuccess<int>>());
      expect(
        (results[0] as DataSuccess<int>).data,
        isNot((results[1] as DataSuccess<int>).data),
      );
      final count = await db
          .customSelect('SELECT COUNT(*) AS n FROM drilling_activities')
          .getSingle();
      expect(count.read<int>('n'), 2);
    } finally {
      await db.close();
    }
  });

  test(
    'failed database opening maps to a failure without an uncaught error',
    () async {
      final directory = await Directory.systemTemp.createTemp('drilling-repo-');
      final uncaught = <Object>[];
      final done = Completer<void>();
      Object? failure;
      try {
        runZonedGuarded(() {
          () async {
            final db = AppDatabase(NativeDatabase(File(directory.path)));
            final repo = DrillingRepository(db);
            await Future<void>.delayed(Duration.zero);
            final result = await repo.saveDraft(
              const ActivityDraftModel(holeId: 'DH-1'),
            );
            expect(
              (result as DataFailed<int>).failure.code,
              FailureCode.database,
            );
            await db.close();
          }().then(
            (_) => done.complete(),
            onError: (Object error) {
              failure = error;
              done.complete();
            },
          );
        }, (error, stack) => uncaught.add(error));
        await done.future.timeout(const Duration(seconds: 2));
        expect(failure, isNull);
        expect(uncaught, isEmpty);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );

  test('failed edit rolls back the original draft', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = DrillingRepository(db);
    try {
      final saved = await repo.saveDraft(
        const ActivityDraftModel(holeId: 'DH-1'),
      );
      final id = (saved as DataSuccess<int>).data;
      final failed = await repo.saveDraft(
        ActivityDraftModel(id: id, holeId: '   '),
      );
      expect((failed as DataFailed<int>).failure.code, FailureCode.database);
      final loaded = await repo.getById(id);
      expect((loaded as DataSuccess).data.holeId, 'DH-1');
    } finally {
      await db.close();
    }
  });
}
