import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/sample_data_cubit.dart';
import 'package:drillvy/features/settings/ui/cubit/sample_data_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('loading sample data ends loaded when the seeder works', () async {
    final cubit = SampleDataCubit(
      SampleDataSeeder(DrillingRepository(db), (name) async => '/tmp/$name'),
    );
    addTearDown(cubit.close);

    await cubit.seed();

    expect(cubit.state.status, SampleDataStatus.loaded);
  });

  test(
    'loading sample data ends in error when a photo cannot be copied',
    () async {
      final cubit = SampleDataCubit(
        SampleDataSeeder(
          DrillingRepository(db),
          (name) async => throw StateError('disk full'),
        ),
      );
      addTearDown(cubit.close);

      await cubit.seed();

      expect(cubit.state.status, SampleDataStatus.error);
    },
  );
}
