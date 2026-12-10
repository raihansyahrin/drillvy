import 'dart:async';

import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'capture reports the sensor as unavailable when its stream ends with no samples',
    () async {
      final service = SensorService(
        accelerometer: () => const Stream.empty(),
        gyroscope: () => const Stream.empty(),
      );

      final result = await service.capture(SensorType.accelerometer);

      expect(
        (result as DataFailed<SensorReadingModel>).failure.code,
        FailureCode.sensorUnavailable,
      );
    },
  );

  test(
    'capture reports the sensor as unavailable when it cannot be started',
    () async {
      final service = SensorService(
        accelerometer: () => throw StateError('no sensor'),
        gyroscope: () => throw StateError('no sensor'),
      );

      final result = await service.capture(SensorType.gyroscope);

      expect(
        (result as DataFailed<SensorReadingModel>).failure.code,
        FailureCode.sensorUnavailable,
      );
    },
  );
}
