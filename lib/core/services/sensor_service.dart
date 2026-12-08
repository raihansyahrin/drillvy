import 'dart:async';
import 'dart:math' as math;

import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';

typedef XyzStream = Stream<({double x, double y, double z})> Function();

class SensorService {
  SensorService({
    required this.accelerometer,
    required this.gyroscope,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final XyzStream accelerometer;
  final XyzStream gyroscope;
  final DateTime Function() _clock;

  Future<DataState<SensorReadingModel>> capture(SensorType type) {
    final samples = <({double x, double y, double z})>[];
    final result = Completer<DataState<SensorReadingModel>>.sync();
    StreamSubscription<({double x, double y, double z})>? subscription;
    Timer? window;
    Timer? timeout;

    void finish(DataState<SensorReadingModel> value) {
      if (result.isCompleted) return;
      window?.cancel();
      timeout?.cancel();
      if (subscription != null) unawaited(subscription.cancel());
      result.complete(value);
    }

    final unavailable = DataFailed<SensorReadingModel>(
      const AppFailure(FailureCode.sensorUnavailable),
    );

    try {
      subscription =
          (type == SensorType.accelerometer ? accelerometer() : gyroscope())
              .listen(
                (sample) {
                  samples.add(sample);
                  window ??= Timer(AppLimits.sensorWindow, () {
                    final count = samples.length;
                    final x =
                        samples.fold<double>(0, (sum, s) => sum + s.x) / count;
                    final y =
                        samples.fold<double>(0, (sum, s) => sum + s.y) / count;
                    final z =
                        samples.fold<double>(0, (sum, s) => sum + s.z) / count;
                    double stdDev(
                      double Function(({double x, double y, double z})) axis,
                      double mean,
                    ) {
                      final variance =
                          samples.fold<double>(0, (sum, s) {
                            final difference = axis(s) - mean;
                            return sum + difference * difference;
                          }) /
                          count;
                      return math.sqrt(variance);
                    }

                    finish(
                      DataSuccess(
                        SensorReadingModel(
                          x: x,
                          y: y,
                          z: z,
                          stdDev: math.max(
                            stdDev((s) => s.x, x),
                            math.max(
                              stdDev((s) => s.y, y),
                              stdDev((s) => s.z, z),
                            ),
                          ),
                          capturedAt: _clock(),
                        ),
                      ),
                    );
                  });
                  timeout?.cancel();
                },
                onError: (Object error, StackTrace stack) {
                  finish(unavailable);
                },
                onDone: () {
                  if (samples.isEmpty) finish(unavailable);
                },
                cancelOnError: true,
              );
      if (samples.isEmpty && !result.isCompleted) {
        timeout = Timer(AppLimits.sensorTimeout, () {
          finish(unavailable);
        });
      }
    } catch (_) {
      finish(unavailable);
    }
    return result.future;
  }

  bool isUnsteady(SensorType type, SensorReadingModel reading) =>
      reading.stdDev >
      (type == SensorType.accelerometer
          ? AppLimits.accelUnsteadyStdDev
          : AppLimits.gyroUnsteadyStdDev);

  ({double pitchDeg, double rollDeg}) tilt(SensorReadingModel accel) => (
    pitchDeg:
        math.atan2(-accel.x, math.sqrt(accel.y * accel.y + accel.z * accel.z)) *
        180 /
        math.pi,
    rollDeg: math.atan2(accel.y, accel.z) * 180 / math.pi,
  );
}
