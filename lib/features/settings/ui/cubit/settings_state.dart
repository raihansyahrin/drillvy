import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class SettingsState extends Equatable {
  const SettingsState({this.themeMode = ThemeMode.system, this.locale});

  final ThemeMode themeMode;
  final Locale? locale;

  SettingsState copyWith({
    ThemeMode? themeMode,
    ValueGetter<Locale?>? locale,
  }) => SettingsState(
    themeMode: themeMode ?? this.themeMode,
    locale: locale == null ? this.locale : locale(),
  );

  @override
  List<Object?> get props => [themeMode, locale];
}
