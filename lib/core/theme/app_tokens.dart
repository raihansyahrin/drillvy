import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTokens extends ThemeExtension<AppTokens> {
  static const double space4 = 4;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double icon16 = 16;
  static const double icon20 = 20;
  static const double icon24 = 24;
  static const double icon28 = 28;

  const AppTokens({
    required this.textPrimary,
    required this.textSecondary,
    required this.surface,
    required this.surfaceRaised,
    required this.cardFill,
    required this.cardBorder,
    required this.fieldFill,
    required this.fieldFillRaised,
    required this.hairline,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.draftAccent,
    required this.submittedAccent,
    required this.offlineChipBg,
    required this.offlineChipFg,
    required this.danger,
    required this.warning,
    required this.headerFadeStart,
    required this.headerFadeEnd,
  });

  final Color textPrimary;
  final Color textSecondary;
  final Color surface;
  final Color surfaceRaised;
  final Color cardFill;
  final Color cardBorder;
  final Color fieldFill;
  final Color fieldFillRaised;
  final Color hairline;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color draftAccent;
  final Color submittedAccent;
  final Color offlineChipBg;
  final Color offlineChipFg;
  final Color danger;
  final Color warning;
  final Color headerFadeStart;
  final Color headerFadeEnd;

  static const light = AppTokens(
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    surface: AppColors.lightSurface,
    surfaceRaised: AppColors.lightSurfaceRaised,
    cardFill: AppColors.lightCardFill,
    cardBorder: AppColors.lightCardBorder,
    fieldFill: AppColors.lightFieldFill,
    fieldFillRaised: AppColors.lightFieldFillRaised,
    hairline: AppColors.lightHairline,
    border: AppColors.lightBorder,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    draftAccent: AppColors.lightDraftAccent,
    submittedAccent: AppColors.lightSubmittedAccent,
    offlineChipBg: AppColors.lightOfflineChipBg,
    offlineChipFg: AppColors.lightOfflineChipFg,
    danger: AppColors.lightDanger,
    warning: AppColors.lightWarning,
    headerFadeStart: AppColors.lightHeaderFadeStart,
    headerFadeEnd: AppColors.lightHeaderFadeEnd,
  );

  static const dark = AppTokens(
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    surface: AppColors.darkSurface,
    surfaceRaised: AppColors.darkSurfaceRaised,
    cardFill: AppColors.darkCardFill,
    cardBorder: AppColors.darkCardBorder,
    fieldFill: AppColors.darkFieldFill,
    fieldFillRaised: AppColors.darkFieldFillRaised,
    hairline: AppColors.darkHairline,
    border: AppColors.darkBorder,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    draftAccent: AppColors.darkDraftAccent,
    submittedAccent: AppColors.darkSubmittedAccent,
    offlineChipBg: AppColors.darkOfflineChipBg,
    offlineChipFg: AppColors.darkOfflineChipFg,
    danger: AppColors.darkDanger,
    warning: AppColors.darkWarning,
    headerFadeStart: AppColors.darkHeaderFadeStart,
    headerFadeEnd: AppColors.darkHeaderFadeEnd,
  );

  @override
  AppTokens copyWith({
    Color? textPrimary,
    Color? textSecondary,
    Color? surface,
    Color? surfaceRaised,
    Color? cardFill,
    Color? cardBorder,
    Color? fieldFill,
    Color? fieldFillRaised,
    Color? hairline,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? draftAccent,
    Color? submittedAccent,
    Color? offlineChipBg,
    Color? offlineChipFg,
    Color? danger,
    Color? warning,
    Color? headerFadeStart,
    Color? headerFadeEnd,
  }) => AppTokens(
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    cardFill: cardFill ?? this.cardFill,
    cardBorder: cardBorder ?? this.cardBorder,
    fieldFill: fieldFill ?? this.fieldFill,
    fieldFillRaised: fieldFillRaised ?? this.fieldFillRaised,
    hairline: hairline ?? this.hairline,
    border: border ?? this.border,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    draftAccent: draftAccent ?? this.draftAccent,
    submittedAccent: submittedAccent ?? this.submittedAccent,
    offlineChipBg: offlineChipBg ?? this.offlineChipBg,
    offlineChipFg: offlineChipFg ?? this.offlineChipFg,
    danger: danger ?? this.danger,
    warning: warning ?? this.warning,
    headerFadeStart: headerFadeStart ?? this.headerFadeStart,
    headerFadeEnd: headerFadeEnd ?? this.headerFadeEnd,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      cardFill: Color.lerp(cardFill, other.cardFill, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      fieldFill: Color.lerp(fieldFill, other.fieldFill, t)!,
      fieldFillRaised: Color.lerp(fieldFillRaised, other.fieldFillRaised, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      draftAccent: Color.lerp(draftAccent, other.draftAccent, t)!,
      submittedAccent: Color.lerp(submittedAccent, other.submittedAccent, t)!,
      offlineChipBg: Color.lerp(offlineChipBg, other.offlineChipBg, t)!,
      offlineChipFg: Color.lerp(offlineChipFg, other.offlineChipFg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      headerFadeStart: Color.lerp(headerFadeStart, other.headerFadeStart, t)!,
      headerFadeEnd: Color.lerp(headerFadeEnd, other.headerFadeEnd, t)!,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
