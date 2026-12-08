import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final light = AppTheme.light().extension<AppTokens>()!;
  final dark = AppTheme.dark().extension<AppTokens>()!;

  test('copying tokens without changes keeps every colour', () {
    final copy = light.copyWith();

    expect(copy.textPrimary, light.textPrimary);
    expect(copy.textSecondary, light.textSecondary);
    expect(copy.surface, light.surface);
    expect(copy.surfaceRaised, light.surfaceRaised);
    expect(copy.border, light.border);
    expect(copy.primary, light.primary);
    expect(copy.onPrimary, light.onPrimary);
    expect(copy.draftAccent, light.draftAccent);
    expect(copy.submittedAccent, light.submittedAccent);
    expect(copy.offlineChipBg, light.offlineChipBg);
    expect(copy.offlineChipFg, light.offlineChipFg);
    expect(copy.danger, light.danger);
    expect(copy.warning, light.warning);
  });

  test('copying tokens replaces only the colours given', () {
    final copy = light.copyWith(
      textPrimary: Colors.red,
      textSecondary: Colors.red,
      surface: Colors.red,
      surfaceRaised: Colors.red,
      border: Colors.red,
      primary: Colors.red,
      onPrimary: Colors.red,
      draftAccent: Colors.red,
      submittedAccent: Colors.red,
      offlineChipBg: Colors.red,
      offlineChipFg: Colors.red,
      danger: Colors.red,
      warning: Colors.red,
    );

    expect([
      copy.textPrimary,
      copy.textSecondary,
      copy.surface,
      copy.surfaceRaised,
      copy.border,
      copy.primary,
      copy.onPrimary,
      copy.draftAccent,
      copy.submittedAccent,
      copy.offlineChipBg,
      copy.offlineChipFg,
      copy.danger,
      copy.warning,
    ], everyElement(Colors.red));
  });

  test('blending tokens at the ends gives the original sets', () {
    expect(light.lerp(dark, 0).surface, light.surface);
    expect(light.lerp(dark, 1).surface, dark.surface);
  });

  test('blending with something that is not tokens keeps the tokens', () {
    expect(light.lerp(null, 0.5), same(light));
  });
}
