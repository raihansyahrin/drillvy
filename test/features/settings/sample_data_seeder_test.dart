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

  test('seeding creates three drafts and three submitted activities with '
      'photos under 100000 bytes', () async {
    await seeder.seed();

    final drafts = await rows(RecordStatus.draft);
    final submitted = await rows(RecordStatus.submitted);

    expect(drafts, hasLength(3));
    expect(submitted, hasLength(3));
    for (final activity in [...drafts, ...submitted]) {
      expect(activity.accelerometer, isNotNull);
      expect(activity.gyroscope, isNotNull);
      final photo = File(activity.photoPath!);
      expect(photo.existsSync(), isTrue);
      expect(photo.lengthSync(), lessThan(AppLimits.maxPhotoBytes));
    }
  });

  test('seeding twice adds six more rows with new uuids', () async {
    await seeder.seed();
    final firstUuids = [
      ...await rows(RecordStatus.draft),
      ...await rows(RecordStatus.submitted),
    ].map((activity) => activity.uuid).toSet();

    await seeder.seed();

    final all = [
      ...await rows(RecordStatus.draft),
      ...await rows(RecordStatus.submitted),
    ];
    expect(all, hasLength(12));
    expect(all.map((activity) => activity.uuid).toSet(), hasLength(12));
    expect(
      all.map((activity) => activity.uuid).toSet().containsAll(firstUuids),
      isTrue,
    );
  });
}
