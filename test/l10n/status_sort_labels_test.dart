import 'dart:io';

import 'package:drillvy/l10n/generated/app_localizations_en.dart';
import 'package:drillvy/l10n/generated/app_localizations_id.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5b item 30: status and sort labels, no Indonesian in the English file.
void main() {
  final en = AppLocalizationsEn();
  final id = AppLocalizationsId();

  test('status and sort labels per language', () {
    expect(en.statusNotComplete, 'Not Complete');
    expect(id.statusNotComplete, 'Belum Selesai');
    expect(en.sortCompleteFirst, 'Status: Complete');
    expect(en.sortNotCompleteFirst, 'Status: Not Complete');
    expect(id.sortCompleteFirst, 'Status: Selesai');
    expect(id.sortNotCompleteFirst, 'Status: Belum selesai');
  });

  test('guard: no Indonesian " dulu" in the English file', () {
    expect(
      File('lib/l10n/app_en.arb').readAsStringSync(),
      isNot(contains(' dulu')),
    );
  });
}
