import 'package:equatable/equatable.dart';

import 'activity_draft_model.dart';
import 'sensor_reading_model.dart';

enum RecordStatus {
  draft,
  submitted;

  String get dbValue => name;

  static RecordStatus fromDb(String value) => RecordStatus.values.byName(value);
}

enum WorkStatus {
  complete,
  notComplete;

  String get dbValue => this == WorkStatus.notComplete ? 'not_complete' : name;

  static WorkStatus fromDb(String value) => switch (value) {
    'complete' => WorkStatus.complete,
    'not_complete' => WorkStatus.notComplete,
    _ => throw ArgumentError.value(value, 'value'),
  };
}

class DrillingActivityModel extends Equatable {
  const DrillingActivityModel({
    required this.id,
    required this.uuid,
    required this.holeId,
    required this.activityDate,
    required this.workStatus,
    required this.photoPath,
    required this.accelerometer,
    required this.gyroscope,
    required this.recordStatus,
    required this.createdAt,
    required this.updatedAt,
    required this.submittedAt,
  });

  final int id;
  final String uuid;
  final String holeId;
  final DateTime? activityDate;
  final WorkStatus? workStatus;
  final String? photoPath;
  final SensorReadingModel? accelerometer;
  final SensorReadingModel? gyroscope;
  final RecordStatus recordStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? submittedAt;

  ActivityDraftModel toDraft() => ActivityDraftModel(
    id: id,
    uuid: uuid,
    holeId: holeId,
    activityDate: activityDate,
    workStatus: workStatus,
    photoPath: photoPath,
    accelerometer: accelerometer,
    gyroscope: gyroscope,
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
    recordStatus,
    createdAt,
    updatedAt,
    submittedAt,
  ];
}
