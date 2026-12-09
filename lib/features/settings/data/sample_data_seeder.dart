import 'package:uuid/uuid.dart';

import '../../drilling/data/models/activity_draft_model.dart';
import '../../drilling/data/models/drilling_activity_model.dart';
import '../../drilling/data/models/sensor_reading_model.dart';
import '../../drilling/data/repositories/drilling_repository.dart';

class SampleDataSeeder {
  SampleDataSeeder(this._repo, this._copyAsset);

  final DrillingRepository _repo;
  final Future<String> Function(String assetName) _copyAsset;

  // Dates are relative to today, so the Home date filters (today, last7,
  // last30, older) each get records. A null asset means no photo. A null
  // accel or gyro means no sensor reading. [accel] and [gyro] are x, y, z.
  static const _samples = [
    (
      holeId: 'DH-101',
      daysAgo: 0,
      status: WorkStatus.complete,
      asset: 'core_1.jpg',
      accel: [0.12, -0.08, 9.81],
      gyro: [0.01, -0.02, 0.00],
      submitted: true,
    ),
    (
      holeId: 'DH-102',
      daysAgo: 1,
      status: WorkStatus.notComplete,
      asset: 'core_2.jpg',
      accel: [-0.25, 0.18, 9.79],
      gyro: [-0.01, 0.01, 0.02],
      submitted: true,
    ),
    (
      holeId: 'DH-103',
      daysAgo: 4,
      status: WorkStatus.complete,
      asset: 'core_3.jpg',
      accel: [0.34, 0.22, 9.75],
      gyro: [0.02, 0.01, -0.01],
      submitted: true,
    ),
    (
      holeId: 'DH-110',
      daysAgo: 2,
      status: WorkStatus.complete,
      asset: 'core_1.jpg',
      accel: [0.08, -0.15, 9.82],
      gyro: [-0.02, 0.00, 0.01],
      submitted: true,
    ),
    (
      holeId: 'DH-105',
      daysAgo: 32,
      status: WorkStatus.complete,
      asset: 'core_2.jpg',
      accel: [-0.31, -0.12, 9.77],
      gyro: [0.01, 0.02, 0.00],
      submitted: true,
    ),
    (
      holeId: 'DH-106',
      daysAgo: 62,
      status: WorkStatus.notComplete,
      asset: 'core_3.jpg',
      accel: [0.19, 0.05, 9.84],
      gyro: [0.00, -0.01, 0.01],
      submitted: true,
    ),
    (
      holeId: 'DH-107',
      daysAgo: 95,
      status: WorkStatus.complete,
      asset: 'core_1.jpg',
      accel: [-0.07, 0.26, 9.78],
      gyro: [0.03, 0.00, -0.02],
      submitted: true,
    ),
    (
      holeId: 'DH-108',
      daysAgo: 370,
      status: WorkStatus.complete,
      asset: 'core_2.jpg',
      accel: [0.21, -0.19, 9.80],
      gyro: [-0.01, 0.02, 0.01],
      submitted: true,
    ),
    (
      holeId: 'DH-109',
      daysAgo: 0,
      status: WorkStatus.notComplete,
      asset: 'core_3.jpg',
      accel: [-0.14, 0.09, 9.80],
      gyro: [0.00, 0.01, -0.01],
      submitted: false,
    ),
    (
      holeId: 'DH-104',
      daysAgo: 10,
      status: WorkStatus.notComplete,
      asset: 'core_1.jpg',
      accel: [0.27, -0.04, 9.76],
      gyro: [0.01, -0.01, 0.00],
      submitted: false,
    ),
    (
      holeId: 'DH-111',
      daysAgo: 6,
      status: WorkStatus.complete,
      asset: null,
      accel: [0.10, 0.12, 9.83],
      gyro: [-0.01, 0.00, 0.02],
      submitted: false,
    ),
    (
      holeId: 'BH-07',
      daysAgo: 10,
      status: WorkStatus.complete,
      asset: 'core_3.jpg',
      accel: null,
      gyro: null,
      submitted: false,
    ),
    (
      holeId: 'DH-112',
      daysAgo: 15,
      status: WorkStatus.notComplete,
      asset: 'core_1.jpg',
      accel: [-0.22, -0.10, 9.72],
      gyro: [0.02, 0.01, 0.00],
      submitted: false,
    ),
    (
      holeId: 'DH-113',
      daysAgo: 25,
      status: WorkStatus.complete,
      asset: 'core_2.jpg',
      accel: [0.05, 0.31, 9.79],
      gyro: [0.00, -0.02, 0.01],
      submitted: false,
    ),
    (
      holeId: 'DH-114',
      daysAgo: 32,
      status: WorkStatus.notComplete,
      asset: 'core_3.jpg',
      accel: null,
      gyro: null,
      submitted: false,
    ),
    (
      holeId: 'DH-115',
      daysAgo: 45,
      status: WorkStatus.complete,
      asset: null,
      accel: [-0.18, 0.14, 9.85],
      gyro: [0.01, 0.00, -0.01],
      submitted: false,
    ),
    (
      holeId: 'A9',
      daysAgo: 190,
      status: WorkStatus.notComplete,
      asset: 'core_1.jpg',
      accel: [0.16, 0.20, 9.78],
      gyro: [-0.02, 0.01, 0.00],
      submitted: false,
    ),
  ];

  Future<int> removeAll() => _repo.deleteSampleActivities();

  Future<void> seed() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // insertSamples submits the first [submitCount] drafts, so submitted go first.
    final ordered = [
      ..._samples.where((sample) => sample.submitted),
      ..._samples.where((sample) => !sample.submitted),
    ];
    final drafts = <ActivityDraftModel>[];
    for (final sample in ordered) {
      final asset = sample.asset;
      final photoPath = asset == null ? null : await _copyAsset(asset);
      drafts.add(
        ActivityDraftModel(
          // The 'sample-' prefix marks the row so removeAll() can find it.
          uuid: 'sample-${const Uuid().v4()}',
          holeId: sample.holeId,
          activityDate: today.subtract(Duration(days: sample.daysAgo)),
          workStatus: sample.status,
          photoPath: photoPath,
          accelerometer: _reading(sample.accel, 0.02, now),
          gyroscope: _reading(sample.gyro, 0.01, now),
        ),
      );
    }
    final submitCount = ordered.where((sample) => sample.submitted).length;
    await _repo.insertSamples(drafts, submitCount: submitCount);
  }

  static SensorReadingModel? _reading(
    List<double>? xyz,
    double stdDev,
    DateTime capturedAt,
  ) {
    if (xyz == null) return null;
    return SensorReadingModel(
      x: xyz[0],
      y: xyz[1],
      z: xyz[2],
      stdDev: stdDev,
      capturedAt: capturedAt,
    );
  }
}
