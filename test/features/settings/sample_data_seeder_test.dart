import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DrillingRepository repo;
  late SampleDataSeeder seeder;
  late Directory photosDir;
  late int copyCalls;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DrillingRepository(db);
    photosDir = await Directory.systemTemp.createTemp('seeder_test_');
    copyCalls = 0;
    seeder = SampleDataSeeder(repo, (assetName) async {
      copyCalls += 1;
      final file = File('${photosDir.path}/${copyCalls}_$assetName')
        ..writeAsBytesSync(List<int>.filled(50000, 7));
      return file.path;
    });
  });

  tearDown(() async {
    await db.close();
    if (photosDir.existsSync()) await photosDir.delete(recursive: true);
  });

  Future<List<DrillingActivityModel>> rows(RecordStatus status) =>
      repo.watchByStatus(status).first;

  Future<List<DrillingActivityModel>> allRows() async => [
    ...await rows(RecordStatus.draft),
    ...await rows(RecordStatus.submitted),
  ];

  // Whole days between the activity date and today, ignoring time and DST.
  int daysAgo(DateTime? date) {
    final now = DateTime.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    return today
        .difference(DateTime.utc(date!.year, date.month, date.day))
        .inDays;
  }

  test('seeding creates 9 drafts and 8 submitted activities with photos '
      'under the size limit', () async {
    await seeder.seed();

    final drafts = await rows(RecordStatus.draft);
    final submitted = await rows(RecordStatus.submitted);

    expect(drafts, hasLength(9));
    expect(submitted, hasLength(8));
    for (final activity in [...drafts, ...submitted]) {
      if (activity.photoPath == null) continue;
      final photo = File(activity.photoPath!);
      expect(photo.existsSync(), isTrue);
      expect(photo.lengthSync(), lessThan(AppLimits.maxPhotoBytes));
    }
  });

  test('seeded set has 10 complete and 7 not complete, 2 without photo and '
      '2 without sensor readings', () async {
    await seeder.seed();
    final all = await allRows();

    expect(
      all.where((a) => a.workStatus == WorkStatus.complete),
      hasLength(10),
    );
    expect(
      all.where((a) => a.workStatus == WorkStatus.notComplete),
      hasLength(7),
    );
    expect(all.where((a) => a.photoPath == null), hasLength(2));
    expect(
      all.where((a) => a.accelerometer == null || a.gyroscope == null),
      hasLength(2),
    );
  });

  test('sensor values stay near gravity when present', () async {
    await seeder.seed();
    for (final activity in await allRows()) {
      final accel = activity.accelerometer;
      if (accel == null) continue;
      expect(accel.z, inInclusiveRange(9.5, 10.0));
      expect(accel.x.abs(), lessThan(1));
      expect(accel.y.abs(), lessThan(1));
      expect(activity.gyroscope!.x.abs(), lessThan(0.1));
    }
  });

  test(
    'seeded dates cover today, yesterday, last 7, last 30 and older',
    () async {
      await seeder.seed();
      final days = (await allRows())
          .map((a) => daysAgo(a.activityDate))
          .toList();

      expect(days, contains(0));
      expect(days, contains(1));
      expect(days.where((d) => d >= 0 && d <= 6), isNotEmpty);
      expect(
        days.where((d) => d >= 7 && d <= 29),
        hasLength(greaterThanOrEqualTo(3)),
      );
      expect(days.where((d) => d > 29), isNotEmpty);
    },
  );

  test(
    'at least 6 submitted records are seeded, some old and some recent',
    () async {
      await seeder.seed();
      final submitted = await rows(RecordStatus.submitted);
      final days = submitted.map((a) => daysAgo(a.activityDate)).toList();

      expect(submitted.length, greaterThanOrEqualTo(6));
      expect(days.where((d) => d <= 7), isNotEmpty);
      expect(days.where((d) => d > 30), isNotEmpty);
    },
  );

  test('seeding twice adds 17 more rows with new uuids', () async {
    await seeder.seed();
    final firstUuids = (await allRows()).map((a) => a.uuid).toSet();

    await seeder.seed();

    final all = await allRows();
    expect(all, hasLength(34));
    expect(all.map((a) => a.uuid).toSet(), hasLength(34));
    expect(all.map((a) => a.uuid).toSet().containsAll(firstUuids), isTrue);
  });
}
