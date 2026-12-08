import 'package:bloc_test/bloc_test.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsService extends Mock implements SettingsService {}

void main() {
  late _MockSettingsService service;

  setUpAll(() {
    registerFallbackValue(ThemeMode.system);
  });

  setUp(() {
    service = _MockSettingsService();
    when(() => service.themeMode()).thenAnswer((_) async => ThemeMode.system);
    when(() => service.locale()).thenAnswer((_) async => null);
    when(() => service.setThemeMode(any())).thenAnswer((_) async {});
    when(() => service.setLocale(any())).thenAnswer((_) async {});
    when(() => service.resetCoachmarks()).thenAnswer((_) async {});
  });

  blocTest<SettingsCubit, SettingsState>(
    'loads the persisted theme and locale',
    setUp: () {
      when(() => service.themeMode()).thenAnswer((_) async => ThemeMode.dark);
      when(() => service.locale()).thenAnswer((_) async => const Locale('id'));
    },
    build: () => SettingsCubit(service),
    act: (cubit) => cubit.load(),
    expect: () => [
      const SettingsState(themeMode: ThemeMode.dark, locale: Locale('id')),
    ],
  );

  blocTest<SettingsCubit, SettingsState>(
    'setThemeMode persists the mode and emits it',
    build: () => SettingsCubit(service),
    act: (cubit) => cubit.setThemeMode(ThemeMode.dark),
    expect: () => [const SettingsState(themeMode: ThemeMode.dark)],
    verify: (_) {
      verify(() => service.setThemeMode(ThemeMode.dark)).called(1);
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'setLocale with null follows the system and removes the stored locale',
    build: () => SettingsCubit(service),
    seed: () => const SettingsState(locale: Locale('id')),
    act: (cubit) => cubit.setLocale(null),
    expect: () => [const SettingsState()],
    verify: (_) {
      verify(() => service.setLocale(null)).called(1);
    },
  );

  blocTest<SettingsCubit, SettingsState>(
    'setLocale persists a chosen locale and emits it',
    build: () => SettingsCubit(service),
    act: (cubit) => cubit.setLocale(const Locale('id')),
    expect: () => [const SettingsState(locale: Locale('id'))],
    verify: (_) {
      verify(() => service.setLocale(const Locale('id'))).called(1);
    },
  );

  test('replayCoachmarks resets the coachmark flags', () async {
    final cubit = SettingsCubit(service);

    await cubit.replayCoachmarks();

    verify(() => service.resetCoachmarks()).called(1);
    await cubit.close();
  });
}
