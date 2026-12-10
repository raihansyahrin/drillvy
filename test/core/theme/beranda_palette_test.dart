import 'dart:math' as math;

import 'package:drillvy/core/theme/app_colors.dart';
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
  group('S1 Strava palette tokens', () {
    test('dark tokens and AppColors match S1 dark Strava palette', () {
      const tokens = AppTokens.dark;
      final themeTokens = AppTheme.dark().extension<AppTokens>()!;

      expect(tokens.surface, const Color(0xFF000000));
      expect(tokens.surfaceRaised, const Color(0xFF141414));
      expect(tokens.textPrimary, const Color(0xFFFFFFFF));
      expect(tokens.textSecondary, const Color(0xFFB3B3B3));
      expect(tokens.primary, const Color(0xFFE8541A));
      expect(tokens.onPrimary, const Color(0xFF000000));
      expect(tokens.draftAccent, const Color(0xFFE8541A));
      expect(tokens.submittedAccent, const Color(0xFF8FE3A8));
      expect(tokens.headerFadeStart, const Color(0x4DE8541A));
      expect(tokens.headerFadeEnd, tokens.surface);

      expect(AppColors.darkSurface, tokens.surface);
      expect(AppColors.darkSurfaceRaised, tokens.surfaceRaised);
      expect(AppColors.darkTextPrimary, tokens.textPrimary);
      expect(AppColors.darkTextSecondary, tokens.textSecondary);
      expect(AppColors.darkPrimary, tokens.primary);
      expect(AppColors.darkOnPrimary, tokens.onPrimary);
      expect(AppColors.darkDraftAccent, tokens.draftAccent);
      expect(AppColors.darkSubmittedAccent, tokens.submittedAccent);
      expect(AppColors.darkBorder, tokens.border);

      expect(themeTokens.surface, tokens.surface);
      expect(themeTokens.surfaceRaised, tokens.surfaceRaised);
      expect(themeTokens.primary, tokens.primary);
      expect(themeTokens.onPrimary, tokens.onPrimary);
      expect(themeTokens.draftAccent, tokens.draftAccent);
      expect(themeTokens.submittedAccent, tokens.submittedAccent);
    });

    test('light tokens and AppColors match S1 light Strava palette', () {
      const tokens = AppTokens.light;
      final themeTokens = AppTheme.light().extension<AppTokens>()!;

      expect(tokens.surface, const Color(0xFFFFFFFF));
      expect(tokens.surfaceRaised, const Color(0xFFF7F7FA));
      expect(tokens.textPrimary, const Color(0xFF242428));
      expect(tokens.textSecondary, const Color(0xFF4A4A55));
      expect(tokens.primary, const Color(0xFFE8541A));
      expect(tokens.onPrimary, const Color(0xFF000000));
      expect(tokens.draftAccent, const Color(0xFFC23A00));
      expect(tokens.submittedAccent, const Color(0xFF17703F));
      expect(tokens.headerFadeStart, const Color(0x38E8541A));
      expect(tokens.headerFadeEnd, tokens.surface);

      expect(AppColors.lightSurface, tokens.surface);
      expect(AppColors.lightSurfaceRaised, tokens.surfaceRaised);
      expect(AppColors.lightTextPrimary, tokens.textPrimary);
      expect(AppColors.lightTextSecondary, tokens.textSecondary);
      expect(AppColors.lightPrimary, tokens.primary);
      expect(AppColors.lightOnPrimary, tokens.onPrimary);
      expect(AppColors.lightDraftAccent, tokens.draftAccent);
      expect(AppColors.lightSubmittedAccent, tokens.submittedAccent);
      expect(AppColors.lightBorder, tokens.border);

      expect(themeTokens.surface, tokens.surface);
      expect(themeTokens.surfaceRaised, tokens.surfaceRaised);
      expect(themeTokens.primary, tokens.primary);
      expect(themeTokens.onPrimary, tokens.onPrimary);
      expect(themeTokens.draftAccent, tokens.draftAccent);
      expect(themeTokens.submittedAccent, tokens.submittedAccent);
    });
  });

  group('S1 Contrast thresholds', () {
    for (final entry in <String, ThemeData>{
      'light': AppTheme.light(),
      'dark': AppTheme.dark(),
    }.entries) {
      test('${entry.key} meets 7:1 text and 4.5:1 orange/accent contrast', () {
        final tokens = entry.value.extension<AppTokens>()!;

        expect(
          _contrastRatio(tokens.textPrimary, tokens.surface),
          greaterThanOrEqualTo(7.0),
          reason: '${entry.key} textPrimary/surface',
        );
        expect(
          _contrastRatio(tokens.textSecondary, tokens.surface),
          greaterThanOrEqualTo(7.0),
          reason: '${entry.key} textSecondary/surface',
        );
        expect(
          _contrastRatio(tokens.textSecondary, tokens.surfaceRaised),
          greaterThanOrEqualTo(7.0),
          reason: '${entry.key} textSecondary/surfaceRaised',
        );
        expect(
          _contrastRatio(tokens.onPrimary, tokens.primary),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} onPrimary/primary (orange pair)',
        );
        expect(
          _contrastRatio(tokens.draftAccent, tokens.surfaceRaised),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} draftAccent/surfaceRaised (orange pair)',
        );
        expect(
          _contrastRatio(tokens.submittedAccent, tokens.surfaceRaised),
          greaterThanOrEqualTo(4.5),
          reason: '${entry.key} submittedAccent/surfaceRaised',
        );
        expect(
          _contrastRatio(tokens.border, tokens.surfaceRaised),
          greaterThanOrEqualTo(3.0),
          reason: '${entry.key} border/surfaceRaised',
        );
      });
    }
  });

  group('S2 Typography', () {
    for (final entry in <String, ThemeData>{
      'light': AppTheme.light(),
      'dark': AppTheme.dark(),
    }.entries) {
      test('${entry.key} restores PlusJakartaSans with all sizes >= 12', () {
        final theme = entry.value;
        expect(theme.textTheme.bodyLarge?.fontFamily, 'PlusJakartaSans');
        expect(theme.textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
        expect(theme.textTheme.titleLarge?.fontFamily, 'PlusJakartaSans');
        expect(theme.textTheme.headlineLarge?.fontFamily, 'PlusJakartaSans');

        final styles = <TextStyle?>[
          theme.textTheme.displayLarge,
          theme.textTheme.displayMedium,
          theme.textTheme.displaySmall,
          theme.textTheme.headlineLarge,
          theme.textTheme.headlineMedium,
          theme.textTheme.headlineSmall,
          theme.textTheme.titleLarge,
          theme.textTheme.titleMedium,
          theme.textTheme.titleSmall,
          theme.textTheme.bodyLarge,
          theme.textTheme.bodyMedium,
          theme.textTheme.bodySmall,
          theme.textTheme.labelLarge,
          theme.textTheme.labelMedium,
          theme.textTheme.labelSmall,
        ];
        for (final style in styles) {
          if (style?.fontSize != null) {
            expect(style!.fontSize, greaterThanOrEqualTo(12.0));
          }
        }
      });
    }
  });
}
