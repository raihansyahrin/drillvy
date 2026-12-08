import '../../drilling/data/models/activity_draft_model.dart';
import '../../drilling/data/models/drilling_activity_model.dart';
import '../../drilling/data/models/sensor_reading_model.dart';
import '../../drilling/data/repositories/drilling_repository.dart';

class SampleDataSeeder {
  SampleDataSeeder(this._repo, this._copyAsset);

  final DrillingRepository _repo;
  final Future<String> Function(String assetName) _copyAsset;

  static const _samples = [
    (
      holeId: 'DH-101',
      daysAgo: 1,
      status: WorkStatus.complete,
      asset: 'core_1.jpg',
      ax: 0.12,
      ay: -0.08,
      az: 9.81,
      gx: 0.01,
      gy: -0.02,
      gz: 0.00,
    ),
    (
      holeId: 'DH-102',
      daysAgo: 2,
      status: WorkStatus.complete,
      asset: 'core_2.jpg',
      ax: -0.25,
      ay: 0.18,
      az: 9.79,
      gx: -0.01,
      gy: 0.01,
      gz: 0.02,
    ),
    (
      holeId: 'DH-103',
      daysAgo: 3,
      status: WorkStatus.notComplete,
      asset: 'core_3.jpg',
      ax: 0.34,
      ay: 0.22,
      az: 9.75,
      gx: 0.02,
      gy: 0.01,
      gz: -0.01,
    ),
    (
      holeId: 'DH-104',
      daysAgo: 0,
      status: WorkStatus.notComplete,
      asset: 'core_1.jpg',
      ax: -0.14,
      ay: 0.09,
      az: 9.80,
      gx: 0.00,
      gy: 0.01,
      gz: -0.01,
    ),
    (
      holeId: 'DH-105',
      daysAgo: 1,
      status: WorkStatus.complete,
      asset: 'core_2.jpg',
      ax: 0.08,
      ay: -0.15,
      az: 9.82,
      gx: -0.02,
      gy: 0.00,
      gz: 0.01,
    ),
    (
      holeId: 'DH-106',
      daysAgo: 2,
      status: WorkStatus.notComplete,
      asset: 'core_3.jpg',
      ax: -0.31,
      ay: -0.12,
      az: 9.77,
      gx: 0.01,
      gy: 0.02,
      gz: 0.00,
    ),
  ];

  Future<void> seed() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final drafts = <ActivityDraftModel>[];
    for (final sample in _samples) {
      final photoPath = await _copyAsset(sample.asset);
      drafts.add(
        ActivityDraftModel(
          holeId: sample.holeId,
          activityDate: today.subtract(Duration(days: sample.daysAgo)),
          workStatus: sample.status,
          photoPath: photoPath,
          accelerometer: SensorReadingModel(
            x: sample.ax,
            y: sample.ay,
            z: sample.az,
            stdDev: 0.02,
            capturedAt: now,
          ),
          gyroscope: SensorReadingModel(
            x: sample.gx,
            y: sample.gy,
            z: sample.gz,
            stdDev: 0.01,
            capturedAt: now,
          ),
        ),
      );
    }
    await _repo.insertSamples(drafts, submitCount: 3);
  }
}
