import 'dart:async';

import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixedNow = DateTime.utc(2026, 12, 8, 9);

  test('averages samples collected over one second', () {
    fakeAsync((async) {
      final accelController =
          StreamController<({double x, double y, double z})>();
      final gyroController =
          StreamController<({double x, double y, double z})>();
      final service = SensorService(
        accelerometer: () => accelController.stream,
        gyroscope: () => gyroController.stream,
        clock: () => fixedNow,
      );

      DataState<SensorReadingModel>? result;
      unawaited(
        service.capture(SensorType.accelerometer).then((value) {
          result = value;
        }),
      );

      async.elapse(const Duration(milliseconds: 50));
      accelController.add((x: 0, y: 9, z: 0));
      async.elapse(const Duration(milliseconds: 450));
      accelController.add((x: 0, y: 10, z: 0));
      async.elapse(const Duration(seconds: 1, milliseconds: 100));

      expect(result, isA<DataSuccess<SensorReadingModel>>());
      final reading = (result as DataSuccess<SensorReadingModel>).data;
      expect(reading.x, closeTo(0, 0.0001));
      expect(reading.y, closeTo(9.5, 0.0001));
      expect(reading.z, closeTo(0, 0.0001));
      expect(reading.capturedAt, fixedNow);

      unawaited(accelController.close());
      unawaited(gyroController.close());
    });
  });

  test('captures gyroscope samples over one second', () {
    fakeAsync((async) {
      final accelController =
          StreamController<({double x, double y, double z})>();
      final gyroController =
          StreamController<({double x, double y, double z})>();
      final service = SensorService(
        accelerometer: () => accelController.stream,
        gyroscope: () => gyroController.stream,
        clock: () => fixedNow,
      );

      DataState<SensorReadingModel>? result;
      unawaited(
        service.capture(SensorType.gyroscope).then((value) {
          result = value;
        }),
      );

      async.elapse(const Duration(milliseconds: 50));
      gyroController.add((x: 0.02, y: 0.04, z: 0.06));
      async.elapse(const Duration(milliseconds: 450));
      gyroController.add((x: 0.04, y: 0.06, z: 0.08));
      async.elapse(const Duration(seconds: 1, milliseconds: 100));

      expect(result, isA<DataSuccess<SensorReadingModel>>());
      final reading = (result as DataSuccess<SensorReadingModel>).data;
      expect(reading.x, closeTo(0.03, 0.0001));
      expect(reading.y, closeTo(0.05, 0.0001));
      expect(reading.z, closeTo(0.07, 0.0001));

      unawaited(accelController.close());
      unawaited(gyroController.close());
    });
  });

  test(
    'reports sensor unavailable when no sample arrives within three seconds',
    () {
      fakeAsync((async) {
        final accelController =
            StreamController<({double x, double y, double z})>();
        final gyroController =
            StreamController<({double x, double y, double z})>();
        final service = SensorService(
          accelerometer: () => accelController.stream,
          gyroscope: () => gyroController.stream,
          clock: () => fixedNow,
        );

        DataState<SensorReadingModel>? result;
        unawaited(
          service.capture(SensorType.accelerometer).then((value) {
            result = value;
          }),
        );

        async.elapse(const Duration(seconds: 3, milliseconds: 100));

        expect(result, isA<DataFailed<SensorReadingModel>>());
        expect(
          (result as DataFailed<SensorReadingModel>).failure.code,
          FailureCode.sensorUnavailable,
        );

        unawaited(accelController.close());
        unawaited(gyroController.close());
      });
    },
  );

  test('reports sensor unavailable when the stream errors', () {
    fakeAsync((async) {
      final accelController =
          StreamController<({double x, double y, double z})>();
      final gyroController =
          StreamController<({double x, double y, double z})>();
      final service = SensorService(
        accelerometer: () => accelController.stream,
        gyroscope: () => gyroController.stream,
        clock: () => fixedNow,
      );

      DataState<SensorReadingModel>? result;
      unawaited(
        service.capture(SensorType.accelerometer).then((value) {
          result = value;
        }),
      );

      async.flushMicrotasks();
      accelController.addError(Exception('sensor failure'));
      async.flushMicrotasks();

      expect(result, isA<DataFailed<SensorReadingModel>>());
      expect(
        (result as DataFailed<SensorReadingModel>).failure.code,
        FailureCode.sensorUnavailable,
      );

      unawaited(accelController.close());
      unawaited(gyroController.close());
    });
  });

  test('marks an accelerometer reading unsteady above 0.5 m/s^2 std-dev', () {
    final service = SensorService(
      accelerometer: () => const Stream.empty(),
      gyroscope: () => const Stream.empty(),
      clock: () => fixedNow,
    );

    final unsteady = SensorReadingModel(
      x: 0,
      y: 0,
      z: 9.81,
      stdDev: 0.51,
      capturedAt: fixedNow,
    );
    final steady = SensorReadingModel(
      x: 0,
      y: 0,
      z: 9.81,
      stdDev: 0.5,
      capturedAt: fixedNow,
    );

    expect(service.isUnsteady(SensorType.accelerometer, unsteady), isTrue);
    expect(service.isUnsteady(SensorType.accelerometer, steady), isFalse);
  });

  test('marks a gyroscope reading unsteady above 0.1 rad/s', () {
    final service = SensorService(
      accelerometer: () => const Stream.empty(),
      gyroscope: () => const Stream.empty(),
      clock: () => fixedNow,
    );

    final unsteady = SensorReadingModel(
      x: 0,
      y: 0,
      z: 0,
      stdDev: 0.11,
      capturedAt: fixedNow,
    );
    final steady = SensorReadingModel(
      x: 0,
      y: 0,
      z: 0,
      stdDev: 0.1,
      capturedAt: fixedNow,
    );

    expect(service.isUnsteady(SensorType.gyroscope, unsteady), isTrue);
    expect(service.isUnsteady(SensorType.gyroscope, steady), isFalse);
  });

  test('capture returns raw device-axis values without remapping', () {
    fakeAsync((async) {
      final accelController =
          StreamController<({double x, double y, double z})>();
      final gyroController =
          StreamController<({double x, double y, double z})>();
      final service = SensorService(
        accelerometer: () => accelController.stream,
        gyroscope: () => gyroController.stream,
        clock: () => fixedNow,
      );

      DataState<SensorReadingModel>? result;
      unawaited(
        service.capture(SensorType.accelerometer).then((value) {
          result = value;
        }),
      );

      async.elapse(const Duration(milliseconds: 50));
      accelController.add((x: 1.25, y: -2.5, z: 9.81));
      async.elapse(const Duration(seconds: 1, milliseconds: 100));

      final reading = (result as DataSuccess<SensorReadingModel>).data;
      expect(reading.x, closeTo(1.25, 0.0001));
      expect(reading.y, closeTo(-2.5, 0.0001));
      expect(reading.z, closeTo(9.81, 0.0001));

      unawaited(accelController.close());
      unawaited(gyroController.close());
    });
  });

  test('tilt is zero pitch and zero roll when the phone lies flat', () {
    final service = SensorService(
      accelerometer: () => const Stream.empty(),
      gyroscope: () => const Stream.empty(),
      clock: () => fixedNow,
    );

    final angles = service.tilt(
      SensorReadingModel(
        x: 0,
        y: 0,
        z: 9.81,
        stdDev: 0,
        capturedAt: fixedNow,
      ),
    );

    expect(angles.pitchDeg, closeTo(0, 0.001));
    expect(angles.rollDeg, closeTo(0, 0.001));
  });

  test('pitch is 90 degrees when x equals minus gravity', () {
    final service = SensorService(
      accelerometer: () => const Stream.empty(),
      gyroscope: () => const Stream.empty(),
      clock: () => fixedNow,
    );

    final angles = service.tilt(
      SensorReadingModel(
        x: -9.81,
        y: 0,
        z: 0,
        stdDev: 0,
        capturedAt: fixedNow,
      ),
    );

    expect(angles.pitchDeg, closeTo(90, 0.001));
  });

  test('cancels the sensor subscription after capture', () {
    fakeAsync((async) {
      var cancelled = false;
      final accelController =
          StreamController<({double x, double y, double z})>(
            onCancel: () {
              cancelled = true;
            },
          );
      final gyroController =
          StreamController<({double x, double y, double z})>();
      final service = SensorService(
        accelerometer: () => accelController.stream,
        gyroscope: () => gyroController.stream,
        clock: () => fixedNow,
      );

      unawaited(service.capture(SensorType.accelerometer));

      async.elapse(const Duration(milliseconds: 50));
      accelController.add((x: 0, y: 0, z: 9.81));
      async.elapse(const Duration(seconds: 1, milliseconds: 100));

      expect(cancelled, isTrue);

      unawaited(accelController.close());
      unawaited(gyroController.close());
    });
  });
}
