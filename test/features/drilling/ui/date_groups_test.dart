import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/ui/helper/date_groups.dart';
import 'package:flutter_test/flutter_test.dart';

DrillingActivityModel _item(int id, DateTime activityDate) {
  final stamp = DateTime(2026, 12, 1);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: 'DH-$id',
    activityDate: activityDate,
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

List<int> _ids(DateGroup group) => [for (final i in group.items) i.id];

void main() {
  final now = DateTime(2026, 12, 10, 15, 30);

  test('empty list gives no groups', () {
    expect(groupByDate([], now), isEmpty);
  });

  test('newest first: buckets in order with midnight boundaries', () {
    final items = [
      _item(1, DateTime(2026, 12, 10)), // today at midnight
      _item(2, DateTime(2026, 12, 9, 23, 59)), // yesterday, last minute
      _item(3, DateTime(2026, 12, 9)), // yesterday at midnight
      _item(4, DateTime(2026, 12, 8)), // 2 days ago
      _item(5, DateTime(2026, 12, 3)), // 7 days ago
      _item(6, DateTime(2026, 12, 2)), // 8 days ago
      _item(7, DateTime(2026, 11, 10)), // 30 days ago
      _item(8, DateTime(2026, 11, 9)), // 31 days ago, November
      _item(9, DateTime(2026, 10, 31)), // October
    ];

    final groups = groupByDate(items, now);

    expect(groups.map((g) => g.kind).toList(), [
      DateGroupKind.today,
      DateGroupKind.yesterday,
      DateGroupKind.last7,
      DateGroupKind.last30,
      DateGroupKind.month,
      DateGroupKind.month,
    ]);
    expect(_ids(groups[0]), [1]);
    expect(_ids(groups[1]), [2, 3]);
    expect(_ids(groups[2]), [4, 5]);
    expect(_ids(groups[3]), [6, 7]);
    expect(groups[4].month, DateTime.utc(2026, 11));
    expect(_ids(groups[4]), [8]);
    expect(groups[5].month, DateTime.utc(2026, 10));
    expect(_ids(groups[5]), [9]);
  });

  test('oldest first reverses the bucket order', () {
    final items = [
      _item(1, DateTime(2026, 12, 10)),
      _item(2, DateTime(2026, 11, 9)),
      _item(3, DateTime(2026, 10, 31)),
    ];

    final groups = groupByDate(items, now, newestFirst: false);

    expect(groups.map((g) => g.kind).toList(), [
      DateGroupKind.month,
      DateGroupKind.month,
      DateGroupKind.today,
    ]);
    expect(groups[0].month, DateTime.utc(2026, 10));
    expect(groups[1].month, DateTime.utc(2026, 11));
  });

  test('keeps the original item order inside a group', () {
    final items = [
      _item(1, DateTime(2026, 12, 8)),
      _item(2, DateTime(2026, 12, 4)),
      _item(3, DateTime(2026, 12, 6)),
    ];

    final groups = groupByDate(items, now, newestFirst: false);

    expect(groups.single.kind, DateGroupKind.last7);
    expect(_ids(groups.single), [1, 2, 3]);
  });

  test('one group per calendar month, newest month first', () {
    final items = [
      _item(1, DateTime(2025, 11, 20)),
      _item(2, DateTime(2026, 9, 20)),
      _item(3, DateTime(2026, 9, 2)),
      _item(4, DateTime(2026, 8, 1)),
    ];

    final groups = groupByDate(items, now);

    expect(groups.map((g) => g.month).toList(), [
      DateTime.utc(2026, 9),
      DateTime.utc(2026, 8),
      DateTime.utc(2025, 11),
    ]);
    expect(_ids(groups[0]), [2, 3]);
  });

  test('a future date counts as today', () {
    final groups = groupByDate([_item(1, DateTime(2026, 12, 11))], now);

    expect(groups.single.kind, DateGroupKind.today);
  });

  test('a missing activity date falls back to updatedAt', () {
    final base = _item(1, DateTime(2026, 12, 10));
    final noDate = DrillingActivityModel(
      id: 2,
      uuid: 'uuid-2',
      holeId: 'DH-2',
      activityDate: null,
      workStatus: null,
      photoPath: null,
      accelerometer: null,
      gyroscope: null,
      recordStatus: RecordStatus.draft,
      createdAt: DateTime(2026, 12, 9),
      updatedAt: DateTime(2026, 12, 9, 8),
      submittedAt: null,
    );

    final groups = groupByDate([base, noDate], now);

    expect(groups.map((g) => g.kind).toList(), [
      DateGroupKind.today,
      DateGroupKind.yesterday,
    ]);
  });
}
