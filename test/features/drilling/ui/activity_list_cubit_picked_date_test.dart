import 'dart:async';

import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepo extends Mock implements DrillingRepository {}

class _MockImages extends Mock implements ImageService {}

DrillingActivityModel _on(int id, DateTime day) => DrillingActivityModel(
  id: id,
  uuid: 'u$id',
  holeId: 'DH-$id',
  activityDate: day,
  workStatus: WorkStatus.complete,
  photoPath: null,
  accelerometer: null,
  gyroscope: null,
  recordStatus: RecordStatus.draft,
  createdAt: day,
  updatedAt: day,
  submittedAt: null,
);

void main() {
  test(
    'a picked-date filter keeps only that day, today if none picked',
    () async {
      final today = DateTime.now();
      final day = DateTime(today.year, today.month, today.day);
      final other = day.subtract(const Duration(days: 3));
      final repo = _MockRepo();
      final feed = StreamController<List<DrillingActivityModel>>();
      when(
        () => repo.watchByStatus(RecordStatus.draft),
      ).thenAnswer((_) => feed.stream);
      final cubit = DraftListCubit(repo, _MockImages())..start();
      addTearDown(() async {
        await cubit.close();
        await feed.close();
      });

      feed.add([_on(1, day), _on(2, other)]);
      await Future<void>.delayed(Duration.zero);

      cubit.setFilter(
        ActivityListFilter(date: DateFilter.picked, pickedDate: other),
      );
      expect(cubit.state.visible.map((a) => a.id), [2]);

      cubit.setFilter(const ActivityListFilter(date: DateFilter.picked));
      expect(cubit.state.visible.map((a) => a.id), [1]);
    },
  );
}
