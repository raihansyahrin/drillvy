import 'package:flutter/material.dart';

import 'app_tokens.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(AppTokens.light, Brightness.light);
  static ThemeData dark() => _build(AppTokens.dark, Brightness.dark);

  static ThemeData _build(AppTokens tokens, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: tokens.primary,
          brightness: brightness,
        ).copyWith(
          primary: tokens.primary,
          onPrimary: tokens.onPrimary,
          surface: tokens.surface,
          onSurface: tokens.textPrimary,
          error: tokens.danger,
        );
    const minimumSize = WidgetStatePropertyAll(Size(64, 56));
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.surface,
      fontFamily: 'PlusJakartaSans',
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textTheme: TextTheme(
        bodyLarge: TextStyle(fontSize: 16, color: tokens.textPrimary),
        bodyMedium: TextStyle(fontSize: 16, color: tokens.textPrimary),
      ),
      filledButtonTheme: const FilledButtonThemeData(
        style: ButtonStyle(minimumSize: minimumSize),
      ),
      elevatedButtonTheme: const ElevatedButtonThemeData(
        style: ButtonStyle(minimumSize: minimumSize),
      ),
      outlinedButtonTheme: const OutlinedButtonThemeData(
        style: ButtonStyle(minimumSize: minimumSize),
      ),
      textButtonTheme: const TextButtonThemeData(
        style: ButtonStyle(minimumSize: minimumSize),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceRaised,
        border: OutlineInputBorder(
          borderSide: BorderSide(color: tokens.border),
        ),
      ),
      extensions: [tokens],
    );
  }
}
