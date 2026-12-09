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
  static const double icon48 = 48;
  static const double icon64 = 64;
  static const double radius8 = 8;
  static const double radius12 = 12;
  static const double radius16 = 16;
  static const double radius20 = 20;
  static const double radius24 = 24;
  static const double radius28 = 28;
  static const double radiusPill = 999;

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
    required this.destructive,
    required this.warning,
    required this.headerFadeStart,
    required this.headerFadeEnd,
    required this.axisX,
    required this.axisY,
    required this.axisZ,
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
  final Color destructive;
  final Color warning;
  final Color headerFadeStart;
  final Color headerFadeEnd;
  final Color axisX;
  final Color axisY;
  final Color axisZ;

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
    destructive: AppColors.lightDestructive,
    warning: AppColors.lightWarning,
    headerFadeStart: AppColors.lightHeaderFadeStart,
    headerFadeEnd: AppColors.lightHeaderFadeEnd,
    axisX: AppColors.lightAxisX,
    axisY: AppColors.lightAxisY,
    axisZ: AppColors.lightAxisZ,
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
    destructive: AppColors.darkDestructive,
    warning: AppColors.darkWarning,
    headerFadeStart: AppColors.darkHeaderFadeStart,
    headerFadeEnd: AppColors.darkHeaderFadeEnd,
    axisX: AppColors.darkAxisX,
    axisY: AppColors.darkAxisY,
    axisZ: AppColors.darkAxisZ,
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
    Color? destructive,
    Color? warning,
    Color? headerFadeStart,
    Color? headerFadeEnd,
    Color? axisX,
    Color? axisY,
    Color? axisZ,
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
    destructive: destructive ?? this.destructive,
    warning: warning ?? this.warning,
    headerFadeStart: headerFadeStart ?? this.headerFadeStart,
    headerFadeEnd: headerFadeEnd ?? this.headerFadeEnd,
    axisX: axisX ?? this.axisX,
    axisY: axisY ?? this.axisY,
    axisZ: axisZ ?? this.axisZ,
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
      destructive: Color.lerp(destructive, other.destructive, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      headerFadeStart: Color.lerp(headerFadeStart, other.headerFadeStart, t)!,
      headerFadeEnd: Color.lerp(headerFadeEnd, other.headerFadeEnd, t)!,
      axisX: Color.lerp(axisX, other.axisX, t)!,
      axisY: Color.lerp(axisY, other.axisY, t)!,
      axisZ: Color.lerp(axisZ, other.axisZ, t)!,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
