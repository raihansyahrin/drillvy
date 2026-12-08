import 'dart:async';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final failure in ['timeout', 'stream error']) {
    test('cancels the sensor subscription after $failure', () async {
      var cancelled = false;
      final controller = StreamController<({double x, double y, double z})>(
        onCancel: () => cancelled = true,
      );
      final service = SensorService(
        accelerometer: () => controller.stream,
        gyroscope: () => const Stream.empty(),
      );

      final capture = service.capture(SensorType.accelerometer);
      if (failure == 'stream error') {
        controller.addError(StateError('sensor failed'));
      }

      expect(await capture, isA<DataFailed<SensorReadingModel>>());
      expect(cancelled, isTrue);
      await controller.close();
    });
  }
}
