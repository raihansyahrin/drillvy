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
  group('L1 Apple color tokens', () {
    test('light tokens and AppColors match Apple light palette', () {
      const tokens = AppTokens.light;
      expect(tokens.surface, const Color(0xFFF2F2F7));
      expect(tokens.surfaceRaised, const Color(0xFFFFFFFF));
      expect(tokens.textPrimary, const Color(0xFF000000));
      expect(tokens.textSecondary, const Color(0xFF505055));
      expect(tokens.border, const Color(0xFF8E8E93));
      expect(tokens.primary, const Color(0xFF0056B3));
      expect(tokens.onPrimary, const Color(0xFFFFFFFF));

      expect(AppColors.lightSurface, tokens.surface);
      expect(AppColors.lightSurfaceRaised, tokens.surfaceRaised);
      expect(AppColors.lightTextPrimary, tokens.textPrimary);
      expect(AppColors.lightTextSecondary, tokens.textSecondary);
      expect(AppColors.lightPrimary, tokens.primary);
    });

    test('dark tokens and AppColors match Apple dark palette', () {
      const tokens = AppTokens.dark;
      expect(tokens.surface, const Color(0xFF000000));
      expect(tokens.surfaceRaised, const Color(0xFF1C1C1E));
      expect(tokens.textPrimary, const Color(0xFFFFFFFF));
      expect(tokens.textSecondary, const Color(0xFFAEAEB2));
      expect(tokens.border, const Color(0xFF8E8E93));
      expect(tokens.primary, const Color(0xFF5AAEFF));
      expect(tokens.onPrimary, const Color(0xFF00152E));

      expect(AppColors.darkSurface, tokens.surface);
      expect(AppColors.darkSurfaceRaised, tokens.surfaceRaised);
      expect(AppColors.darkTextPrimary, tokens.textPrimary);
      expect(AppColors.darkTextSecondary, tokens.textSecondary);
      expect(AppColors.darkPrimary, tokens.primary);
    });
  });

  group('L2 WCAG contrast requirements', () {
    for (final entry in <String, AppTokens>{
      'light': AppTokens.light,
      'dark': AppTokens.dark,
    }.entries) {
      test('${entry.key} tokens meet minimum contrast ratios', () {
        final tokens = entry.value;
        final checks = <(String, Color, Color, double)>[
          ('textPrimary/surface', tokens.textPrimary, tokens.surface, 7.0),
          ('textSecondary/surface', tokens.textSecondary, tokens.surface, 7.0),
          (
            'textSecondary/surfaceRaised',
            tokens.textSecondary,
            tokens.surfaceRaised,
            7.0,
          ),
          ('onPrimary/primary', tokens.onPrimary, tokens.primary, 7.0),
          ('border/surfaceRaised', tokens.border, tokens.surfaceRaised, 3.0),
          (
            'draftAccent/surfaceRaised',
            tokens.draftAccent,
            tokens.surfaceRaised,
            4.5,
          ),
          (
            'submittedAccent/surfaceRaised',
            tokens.submittedAccent,
            tokens.surfaceRaised,
            4.5,
          ),
          ('danger/surfaceRaised', tokens.danger, tokens.surfaceRaised, 4.5),
        ];

        for (final check in checks) {
          final ratio = _contrastRatio(check.$2, check.$3);
          expect(
            ratio,
            greaterThanOrEqualTo(check.$4),
            reason: '${entry.key} ${check.$1} contrast was $ratio',
          );
        }
      });
    }
  });

  group('L3 Apple shape and typography', () {
    for (final entry in <String, (ThemeData, AppTokens, Brightness)>{
      'light': (AppTheme.light(), AppTokens.light, Brightness.light),
      'dark': (AppTheme.dark(), AppTokens.dark, Brightness.dark),
    }.entries) {
      test('${entry.key} theme uses system font and >= 12 body 17 type', () {
        final theme = entry.value.$1;
        final brightness = entry.value.$3;
        final defaultTheme = ThemeData(
          useMaterial3: true,
          brightness: brightness,
        );

        expect(theme.textTheme.bodyLarge?.fontFamily, isNot('PlusJakartaSans'));
        expect(
          theme.textTheme.bodyLarge?.fontFamily,
          defaultTheme.textTheme.bodyLarge?.fontFamily,
        );
        expect(theme.textTheme.bodyLarge?.fontSize, 17.0);
        expect(theme.textTheme.bodyMedium?.fontSize, 17.0);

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

      test('${entry.key} theme shapes, scaffold, and app bar match L3', () {
        final theme = entry.value.$1;
        final tokens = entry.value.$2;

        expect(theme.scaffoldBackgroundColor, tokens.surface);
        expect(theme.colorScheme.surface, tokens.surface);

        expect(theme.cardTheme.color, tokens.surfaceRaised);
        final cardShape = theme.cardTheme.shape;
        expect(cardShape, isA<RoundedRectangleBorder>());
        expect(
          (cardShape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(20),
        );

        for (final style in <ButtonStyle?>[
          theme.filledButtonTheme.style,
          theme.elevatedButtonTheme.style,
          theme.outlinedButtonTheme.style,
        ]) {
          expect(style?.shape?.resolve(<WidgetState>{}), isA<StadiumBorder>());
          expect(
            style?.minimumSize?.resolve(<WidgetState>{})?.height,
            greaterThanOrEqualTo(50),
          );
        }

        expect(theme.inputDecorationTheme.filled, isTrue);
        expect(theme.inputDecorationTheme.fillColor, tokens.surfaceRaised);
        final inputBorder = theme.inputDecorationTheme.border;
        expect(inputBorder, isA<OutlineInputBorder>());
        expect(
          (inputBorder! as OutlineInputBorder).borderRadius,
          BorderRadius.circular(12),
        );

        expect(theme.appBarTheme.elevation, 0);
        expect(theme.appBarTheme.scrolledUnderElevation, 0);
        expect(theme.appBarTheme.backgroundColor, tokens.surface);
      });
    }
  });
}
