import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DataState and AppFailure', () {
    test('DataFailed carries the failure code', () {
      const DataState<int> state = DataFailed<int>(
        AppFailure(FailureCode.database),
      );

      expect(
        (state as DataFailed<int>).failure.code,
        FailureCode.database,
      );
    });

    test('DataSuccess carries the data value', () {
      const DataState<int> state = DataSuccess<int>(42);

      expect((state as DataSuccess<int>).data, 42);
    });

    test('AppFailure equality uses code only when cause is null', () {
      expect(
        const AppFailure(FailureCode.database),
        const AppFailure(FailureCode.database),
      );
      expect(
        const AppFailure(FailureCode.database),
        isNot(const AppFailure(FailureCode.notFound)),
      );
      expect(
        const AppFailure(FailureCode.database, 'a'),
        isNot(const AppFailure(FailureCode.database, 'b')),
      );
    });
  });

  group('AppLimits', () {
    test('defines the expected numeric limits', () {
      expect(AppLimits.maxPhotoBytes, 100000);
      expect(AppLimits.maxHoleIdLength, 50);
      expect(AppLimits.sensorWindow, const Duration(seconds: 1));
      expect(AppLimits.sensorTimeout, const Duration(seconds: 3));
      expect(AppLimits.accelUnsteadyStdDev, 0.5);
      expect(AppLimits.gyroUnsteadyStdDev, 0.1);
      expect(AppLimits.autosaveDebounce, const Duration(milliseconds: 800));
      expect(AppLimits.undoDuration, const Duration(seconds: 8));
    });
  });
}
