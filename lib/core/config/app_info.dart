import 'package:flutter/foundation.dart';

abstract final class AppInfo {
  static const name = 'Drillvy';
  static const version = '1.1.0';
  static const build = '5002';
  static String get full => '$version+$build';

  /// Sample data tools show in every build except release.
  static bool get showSampleData => !kReleaseMode;
}
