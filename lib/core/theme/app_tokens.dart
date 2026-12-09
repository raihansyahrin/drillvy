import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.textPrimary,
    required this.textSecondary,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.draftAccent,
    required this.submittedAccent,
    required this.offlineChipBg,
    required this.offlineChipFg,
    required this.danger,
    required this.warning,
  });

  final Color textPrimary;
  final Color textSecondary;
  final Color surface;
  final Color surfaceRaised;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color draftAccent;
  final Color submittedAccent;
  final Color offlineChipBg;
  final Color offlineChipFg;
  final Color danger;
  final Color warning;

  static const light = AppTokens(
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    surface: AppColors.lightSurface,
    surfaceRaised: AppColors.lightSurfaceRaised,
    border: AppColors.lightBorder,
    primary: AppColors.lightPrimary,
    onPrimary: AppColors.lightOnPrimary,
    draftAccent: AppColors.lightDraftAccent,
    submittedAccent: AppColors.lightSubmittedAccent,
    offlineChipBg: AppColors.lightOfflineChipBg,
    offlineChipFg: AppColors.lightOfflineChipFg,
    danger: AppColors.lightDanger,
    warning: AppColors.lightWarning,
  );

  static const dark = AppTokens(
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    surface: AppColors.darkSurface,
    surfaceRaised: AppColors.darkSurfaceRaised,
    border: AppColors.darkBorder,
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    draftAccent: AppColors.darkDraftAccent,
    submittedAccent: AppColors.darkSubmittedAccent,
    offlineChipBg: AppColors.darkOfflineChipBg,
    offlineChipFg: AppColors.darkOfflineChipFg,
    danger: AppColors.darkDanger,
    warning: AppColors.darkWarning,
  );

  @override
  AppTokens copyWith({
    Color? textPrimary,
    Color? textSecondary,
    Color? surface,
    Color? surfaceRaised,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? draftAccent,
    Color? submittedAccent,
    Color? offlineChipBg,
    Color? offlineChipFg,
    Color? danger,
    Color? warning,
  }) => AppTokens(
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    border: border ?? this.border,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    draftAccent: draftAccent ?? this.draftAccent,
    submittedAccent: submittedAccent ?? this.submittedAccent,
    offlineChipBg: offlineChipBg ?? this.offlineChipBg,
    offlineChipFg: offlineChipFg ?? this.offlineChipFg,
    danger: danger ?? this.danger,
    warning: warning ?? this.warning,
  );

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      draftAccent: Color.lerp(draftAccent, other.draftAccent, t)!,
      submittedAccent: Color.lerp(submittedAccent, other.submittedAccent, t)!,
      offlineChipBg: Color.lerp(offlineChipBg, other.offlineChipBg, t)!,
      offlineChipFg: Color.lerp(offlineChipFg, other.offlineChipFg, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
    );
  }
}

extension AppTokensX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
