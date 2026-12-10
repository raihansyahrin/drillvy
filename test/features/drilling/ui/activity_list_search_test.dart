import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

// Law: search keeps a record when the query is a case-insensitive part of its
// hole ID, or when its work status is one of the statuses the UI matched to
// the query. A blank query keeps everything. Search works together with the
// sheet filter and survives new data from the database. The tab count
// (state.items) never changes.

class _MockRepo extends Mock implements DrillingRepository {}

class _MockImages extends Mock implements ImageService {}

SensorReadingModel _reading(double x, double y, double z) => SensorReadingModel(
  x: x,
  y: y,
  z: z,
  stdDev: 0.01,
  capturedAt: DateTime(2026, 12, 8),
);

DrillingActivityModel _item(
  int id,
  String holeId,
  WorkStatus? status, {
  DateTime? date,
  SensorReadingModel? accel,
  SensorReadingModel? gyro,
  bool noDate = false,
}) {
  final now = DateTime(2026, 12, 8, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: noDate ? null : (date ?? DateTime(2026, 12, 8)),
    workStatus: status,
    photoPath: null,
    accelerometer: accel,
    gyroscope: gyro,
    recordStatus: RecordStatus.draft,
    createdAt: now,
    updatedAt: now,
    submittedAt: null,
  );
}

void main() {
  late _MockRepo repo;
  late StreamController<List<DrillingActivityModel>> drafts;
  late ActivityListCubit cubit;

  final items = [
    _item(1, 'DH-101', WorkStatus.complete),
    _item(2, 'dh-102', WorkStatus.notComplete),
    _item(3, 'BH-07', WorkStatus.complete),
    _item(4, 'A9', null),
  ];

  setUp(() async {
    repo = _MockRepo();
    drafts = StreamController<List<DrillingActivityModel>>.broadcast();
    when(
      () => repo.watchByStatus(RecordStatus.draft),
    ).thenAnswer((_) => drafts.stream);
    cubit = ActivityListCubit(repo, _MockImages(), RecordStatus.draft)..start();
    drafts.add(items);
    await Future<void>.delayed(Duration.zero);
  });

  tearDown(() async {
    await cubit.close();
    await drafts.close();
  });

  List<int> ids() => cubit.state.visible.map((e) => e.id).toList();

  test('matches part of the hole ID, ignoring case', () {
    cubit.setQuery('dh-10');
    expect(ids(), [1, 2]);
    cubit.setQuery('BH');
    expect(ids(), [3]);
  });

  test('blank or spaces-only query keeps every record', () {
    cubit.setQuery('   ');
    expect(ids(), [1, 2, 3, 4]);
    cubit.setQuery('');
    expect(ids(), [1, 2, 3, 4]);
  });

  test('trims spaces around the query', () {
    cubit.setQuery('  a9 ');
    expect(ids(), [4]);
  });

  test('matches records whose work status the UI matched to the query', () {
    cubit.setQuery('selesai', statuses: {WorkStatus.complete});
    expect(ids(), [1, 3]);
  });

  test('a record with no work status only matches by hole ID', () {
    cubit.setQuery('zzz', statuses: {WorkStatus.complete});
    expect(ids(), [1, 3]);
    cubit.setQuery('zzz');
    expect(ids(), isEmpty);
    cubit.setQuery('a9', statuses: {WorkStatus.complete});
    expect(ids(), [1, 3, 4]);
  });

  test('works together with the sheet filter', () {
    cubit.setFilter(const ActivityListFilter(status: StatusFilter.complete));
    cubit.setQuery('dh');
    expect(ids(), [1]);
  });

  test('sheet filter change keeps the query', () {
    cubit.setQuery('dh');
    cubit.setFilter(const ActivityListFilter(status: StatusFilter.notComplete));
    expect(ids(), [2]);
  });

  test('new data from the database keeps the query applied', () async {
    cubit.setQuery('bh');
    drafts.add([...items, _item(5, 'BH-08', WorkStatus.complete)]);
    await Future<void>.delayed(Duration.zero);
    expect(ids(), [3, 5]);
  });

  test('query does not change the tab count or the filter dot', () {
    cubit.setQuery('bh');
    expect(cubit.state.items.length, 4);
    expect(cubit.state.filter.isActive, isFalse);
  });

  group('date and sensor values', () {
    final rich = [
      _item(
        1,
        'DH-1',
        WorkStatus.complete,
        date: DateTime(2026, 12, 10),
        accel: _reading(0.123, -4.5, 9.812),
        gyro: _reading(0.001, 0.002, -0.003),
      ),
      _item(
        2,
        'DH-2',
        WorkStatus.complete,
        date: DateTime(2026, 11, 25),
        accel: _reading(0.2, 0.3, 9.7),
      ),
      _item(3, 'DH-3', null, noDate: true),
    ];
    // Same text the cards show, e.g. "Thu, 10 Dec 2026".
    String dateText(DateTime d) => 'D${d.day}-M${d.month}-Y${d.year}';

    setUp(() async {
      drafts.add(rich);
      await Future<void>.delayed(Duration.zero);
    });

    test('matches the date text shown on the card', () {
      cubit.setQuery('d10-m12', dateText: dateText);
      expect(ids(), [1]);
      cubit.setQuery('y2026', dateText: dateText);
      expect(ids(), [1, 2]);
    });

    test('matches the ISO date', () {
      cubit.setQuery('2026-11-25', dateText: dateText);
      expect(ids(), [2]);
    });

    test('a record without a date is skipped by date search, not a crash', () {
      cubit.setQuery('y2026', dateText: dateText);
      expect(ids(), isNot(contains(3)));
    });

    test('matches an accelerometer value with 3 decimals', () {
      cubit.setQuery('9.812');
      expect(ids(), [1]);
      cubit.setQuery('-4.5');
      expect(ids(), [1]);
    });

    test('matches a gyroscope value', () {
      cubit.setQuery('-0.003');
      expect(ids(), [1]);
    });

    test('a comma works as the decimal point', () {
      cubit.setQuery('9,812');
      expect(ids(), [1]);
    });

    test('records without sensor readings only match by the other fields', () {
      cubit.setQuery('9.7');
      expect(ids(), [2]);
    });
  });
}
