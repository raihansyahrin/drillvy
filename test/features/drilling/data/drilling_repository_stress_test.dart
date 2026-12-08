import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stress: watchByStatus returns 10000 drafts in order', () async {
    final db = AppDatabase(NativeDatabase.memory());
    var tick = 0;
    final baseTime = DateTime.utc(2026, 12, 8);
    var uuidCounter = 0;

    final repo = DrillingRepository(
      db,
      clock: () {
        tick += 1;
        return baseTime.add(Duration(milliseconds: tick));
      },
      newUuid: () {
        uuidCounter += 1;
        return 'uuid-$uuidCounter';
      },
    );

    try {
      final drafts = List.generate(
        10000,
        (index) => ActivityDraftModel(
          holeId: 'DH-${(index + 1).toString().padLeft(5, '0')}',
        ),
      );

      await repo.insertSamples(drafts, submitCount: 0);

      final rows = await repo.watchByStatus(RecordStatus.draft).first;
      expect(rows.length, 10000);
      expect(rows.first.holeId, 'DH-10000');
      expect(rows.last.holeId, 'DH-00001');
    } finally {
      await db.close();
    }
  });
}
