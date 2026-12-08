import 'package:equatable/equatable.dart';

enum SensorType {
  accelerometer,
  gyroscope;

  String get dbValue => name;

  static SensorType fromDb(String value) => SensorType.values.byName(value);
}

class SensorReadingModel extends Equatable {
  const SensorReadingModel({
    required this.x,
    required this.y,
    required this.z,
    required this.stdDev,
    required this.capturedAt,
  });

  final double x;
  final double y;
  final double z;
  final double stdDev;
  final DateTime capturedAt;

  @override
  List<Object?> get props => [x, y, z, stdDev, capturedAt];
}
