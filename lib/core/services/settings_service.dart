import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferencesAsync _prefs;

  static const _themeKey = 'themeMode';
  static const _localeKey = 'locale';
  static const _coachmarkPrefix = 'coachmark.';
  static const _languageChosenKey = 'languageChosen';
  static const _pendingPhotoTargetKey = 'pendingPhotoTarget';
  static const _gridLayoutKey = 'homeGridLayout';

  Future<ThemeMode> themeMode() async {
    final value = await _prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  Future<Locale?> locale() async {
    final value = await _prefs.getString(_localeKey);
    return value == null ? null : Locale(value);
  }

  Future<void> setLocale(Locale? locale) => locale == null
      ? _prefs.remove(_localeKey)
      : _prefs.setString(_localeKey, locale.languageCode);

  Future<bool> coachmarkSeen(String key) async =>
      await _prefs.getBool('$_coachmarkPrefix$key') ?? false;

  Future<void> markCoachmarkSeen(String key) =>
      _prefs.setBool('$_coachmarkPrefix$key', true);

  Future<void> resetCoachmarks() async {
    final keys = await _prefs.getKeys();
    await _prefs.clear(
      allowList: keys.where((key) => key.startsWith(_coachmarkPrefix)).toSet(),
    );
  }

  Future<bool> languageChosen() async =>
      await _prefs.getBool(_languageChosenKey) ?? false;

  Future<void> markLanguageChosen() => _prefs.setBool(_languageChosenKey, true);

  Future<bool> gridLayout() async =>
      await _prefs.getBool(_gridLayoutKey) ?? false;

  Future<void> setGridLayout(bool grid) => _prefs.setBool(_gridLayoutKey, grid);

  Future<int?> pendingPhotoTarget() => _prefs.getInt(_pendingPhotoTargetKey);

  Future<void> setPendingPhotoTarget(int? id) => id == null
      ? _prefs.remove(_pendingPhotoTargetKey)
      : _prefs.setInt(_pendingPhotoTargetKey, id);
}
