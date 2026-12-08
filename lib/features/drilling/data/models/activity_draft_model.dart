import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show ValueGetter;

import 'drilling_activity_model.dart';
import 'sensor_reading_model.dart';

class ActivityDraftModel extends Equatable {
  const ActivityDraftModel({
    this.id,
    this.uuid,
    this.holeId = '',
    this.activityDate,
    this.workStatus,
    this.photoPath,
    this.accelerometer,
    this.gyroscope,
  });

  static const empty = ActivityDraftModel();

  final int? id;
  final String? uuid;
  final String holeId;
  final DateTime? activityDate;
  final WorkStatus? workStatus;
  final String? photoPath;
  final SensorReadingModel? accelerometer;
  final SensorReadingModel? gyroscope;

  ActivityDraftModel copyWith({
    ValueGetter<int?>? id,
    ValueGetter<String?>? uuid,
    String? holeId,
    ValueGetter<DateTime?>? activityDate,
    ValueGetter<WorkStatus?>? workStatus,
    ValueGetter<String?>? photoPath,
    ValueGetter<SensorReadingModel?>? accelerometer,
    ValueGetter<SensorReadingModel?>? gyroscope,
  }) => ActivityDraftModel(
    id: id == null ? this.id : id(),
    uuid: uuid == null ? this.uuid : uuid(),
    holeId: holeId ?? this.holeId,
    activityDate: activityDate == null ? this.activityDate : activityDate(),
    workStatus: workStatus == null ? this.workStatus : workStatus(),
    photoPath: photoPath == null ? this.photoPath : photoPath(),
    accelerometer: accelerometer == null ? this.accelerometer : accelerometer(),
    gyroscope: gyroscope == null ? this.gyroscope : gyroscope(),
  );

  @override
  List<Object?> get props => [
    id,
    uuid,
    holeId,
    activityDate,
    workStatus,
    photoPath,
    accelerometer,
    gyroscope,
  ];
}
