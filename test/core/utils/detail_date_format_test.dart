import 'package:drillvy/core/utils/detail_date_format.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// Law: the detail date is the longest form that fits one line.
// Ahem at fontSize 10 is 10 px per character, so widths are exact:
// en long 26 chars = 260, en medium 21 = 210, en short 16 = 160.
// id long 23 chars = 230, id medium 18 = 180, id short 16 = 160.
void main() {
  setUpAll(() => initializeDateFormatting());

  final date = DateTime(2026, 12, 10);
  const style = TextStyle(fontFamily: 'Ahem', fontSize: 10);

  String fmt(String locale, double width) =>
      formatDetailDate(locale, date, width, style);

  test('en: full form when it fits, then short month, then short weekday', () {
    expect(fmt('en', 260), 'Thursday, 10 December 2026');
    expect(fmt('en', 259), 'Thursday, 10 Dec 2026');
    expect(fmt('en', 210), 'Thursday, 10 Dec 2026');
    expect(fmt('en', 209), 'Thu, 10 Dec 2026');
    expect(fmt('en', 0), 'Thu, 10 Dec 2026');
  });

  test('id: full form when it fits, then short month, then short weekday', () {
    expect(fmt('id', 230), 'Kamis, 10 Desember 2026');
    expect(fmt('id', 229), 'Kamis, 10 Des 2026');
    expect(fmt('id', 180), 'Kamis, 10 Des 2026');
    expect(fmt('id', 179), 'Kam, 10 Des 2026');
  });
}
