import 'dart:io';

import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 14: border radius comes from AppTokens, not raw numbers.
// Law: AppTokens exposes radius8, radius12, radius16, radius20, radius24,
// radius28 and radiusPill = 999; no lib file passes a radius literal > 3.

final _radiusLiteral = RegExp(
  r'(Radius\.circular|BorderRadius\.circular|borderRadius\s*:|\bradius\s*:)\s*(\d+(?:\.\d+)?)',
);

void main() {
  test('AppTokens defines the radius scale', () {
    expect(AppTokens.radius8, 8);
    expect(AppTokens.radius12, 12);
    expect(AppTokens.radius16, 16);
    expect(AppTokens.radius20, 20);
    expect(AppTokens.radius24, 24);
    expect(AppTokens.radius28, 28);
    expect(AppTokens.radiusPill, 999);
  });

  test('no raw radius literal above 3 outside app_tokens.dart', () {
    final files =
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) => !f.path.startsWith('lib/l10n/generated/'))
            .where((f) => !f.path.endsWith('core/theme/app_tokens.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    final offenders = <String>[];
    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        for (final match in _radiusLiteral.allMatches(lines[i])) {
          final value = double.parse(match.group(2)!);
          if (value > 3) {
            offenders.add('${file.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'Use an AppTokens radius constant instead of:\n'
          '${offenders.join('\n')}',
    );
  });
}
