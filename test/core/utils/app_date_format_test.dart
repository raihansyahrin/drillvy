import 'package:drillvy/core/utils/app_date_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// Round 5 item 6: one date format everywhere, `EEE, d MMM y`.
// Law: AppDateFormat.date(DateTime, localeName) returns that pattern.

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('id');
  });

  test('English uses EEE, d MMM y', () {
    expect(AppDateFormat.date(DateTime(2026, 12, 9), 'en'), 'Wed, 9 Dec 2026');
  });

  test('Indonesian uses the same pattern with local names', () {
    expect(AppDateFormat.date(DateTime(2026, 12, 9), 'id'), 'Rab, 9 Des 2026');
  });

  test('a single-digit day is not zero padded', () {
    expect(AppDateFormat.date(DateTime(2026, 3, 5), 'en'), 'Thu, 5 Mar 2026');
  });

  test('repeated calls give the same text (cached formatter)', () {
    final date = DateTime(2026, 12, 9);
    expect(AppDateFormat.date(date, 'en'), AppDateFormat.date(date, 'en'));
  });
}
