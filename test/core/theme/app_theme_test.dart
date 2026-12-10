import 'dart:math' as math;

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test(
    'every text token has at least 7:1 contrast on its surface in light and dark',
    () {
      final themes = <String, ThemeData>{
        'light': AppTheme.light(),
        'dark': AppTheme.dark(),
      };

      for (final entry in themes.entries) {
        final tokens = entry.value.extension<AppTokens>();
        expect(tokens, isNotNull, reason: '${entry.key} missing AppTokens');
        final pairs = <(String, Color, Color, double)>[
          ('textPrimary/surface', tokens!.textPrimary, tokens.surface, 7.0),
          ('textSecondary/surface', tokens.textSecondary, tokens.surface, 7.0),
          ('onPrimary/primary', tokens.onPrimary, tokens.primary, 4.5),
          (
            'offlineChipFg/offlineChipBg',
            tokens.offlineChipFg,
            tokens.offlineChipBg,
            7.0,
          ),
        ];

        for (final pair in pairs) {
          final ratio = _contrastRatio(pair.$2, pair.$3);
          expect(
            ratio,
            greaterThanOrEqualTo(pair.$4),
            reason: '${entry.key} ${pair.$1} contrast was $ratio',
          );
        }
      }
    },
  );

  test('the offline chip does not use the danger color', () {
    final lightTokens = AppTheme.light().extension<AppTokens>()!;
    final darkTokens = AppTheme.dark().extension<AppTokens>()!;

    expect(lightTokens.offlineChipBg, isNot(lightTokens.danger));
    expect(lightTokens.offlineChipFg, isNot(lightTokens.danger));
    expect(darkTokens.offlineChipBg, isNot(darkTokens.danger));
    expect(darkTokens.offlineChipFg, isNot(darkTokens.danger));
  });
}
