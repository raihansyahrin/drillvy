import 'dart:io';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 22: orange is #E8541A, black text on it stays >= 5.5:1.
double _ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('onPrimary on primary is at least 5.5:1 in both themes', () {
    for (final t in [AppTokens.light, AppTokens.dark]) {
      expect(_ratio(t.onPrimary, t.primary), greaterThanOrEqualTo(5.5));
    }
    expect(
      AppTheme.dark().extension<AppTokens>()!.primary,
      const Color(0xFFE8541A),
    );
  });

  test('no FC4C02 literal is left in lib', () {
    final hits = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().toUpperCase().contains('FC4C02'))
        .map((f) => f.path)
        .toList();
    expect(hits, isEmpty);
  });
}
