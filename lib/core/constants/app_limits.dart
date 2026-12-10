abstract final class AppLimits {
  static const maxPhotoBytes = 100000;
  static const maxHoleIdLength = 50;
  static const sensorWindow = Duration(seconds: 1);
  static const sensorTimeout = Duration(seconds: 3);
  static const accelUnsteadyStdDev = 0.5;
  static const gyroUnsteadyStdDev = 0.1;
  static const autosaveDebounce = Duration(milliseconds: 800);
  static const undoDuration = Duration(seconds: 4);
  static const infoSnackbarDuration = Duration(seconds: 3);

  /// Check-mark pill after a save or submit. Short on purpose: it never
  /// blocks touches, it only confirms.
  static const confirmationDuration = Duration(milliseconds: 1200);
}
