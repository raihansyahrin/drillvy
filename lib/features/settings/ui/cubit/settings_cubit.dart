import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/settings_service.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._service) : super(const SettingsState());

  final SettingsService _service;

  Future<void> load() async {
    final themeMode = await _service.themeMode();
    final locale = await _service.locale();
    emit(SettingsState(themeMode: themeMode, locale: locale));
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _service.setThemeMode(mode);
    emit(state.copyWith(themeMode: mode));
  }

  Future<void> setLocale(Locale? locale) async {
    await _service.setLocale(locale);
    emit(state.copyWith(locale: () => locale));
  }

  Future<void> replayCoachmarks() => _service.resetCoachmarks();
}
