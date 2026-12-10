import 'package:intl/intl.dart';

/// The one date format of the app: `EEE, d MMM y` (Wed, 9 Dec 2026).
abstract final class AppDateFormat {
  static final Map<String, DateFormat> _formats = {};

  static String date(DateTime date, String localeName) => _formats
      .putIfAbsent(localeName, () => DateFormat('EEE, d MMM y', localeName))
      .format(date);
}
