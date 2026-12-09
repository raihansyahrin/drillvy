import 'package:drillvy/core/services/settings_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late SettingsService service;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    service = SettingsService(SharedPreferencesAsync());
  });

  test('theme mode defaults to system and persists dark', () async {
    expect(await service.themeMode(), ThemeMode.system);

    await service.setThemeMode(ThemeMode.dark);

    expect(await service.themeMode(), ThemeMode.dark);
  });

  test('locale defaults to null and persists id', () async {
    expect(await service.locale(), isNull);

    await service.setLocale(const Locale('id'));
    expect(await service.locale(), const Locale('id'));

    await service.setLocale(null);
    expect(await service.locale(), isNull);
  });

  test('coachmark flags persist and reset', () async {
    expect(await service.coachmarkSeen('home'), isFalse);
    expect(await service.coachmarkSeen('form'), isFalse);

    await service.markCoachmarkSeen('home');
    await service.markCoachmarkSeen('form');

    expect(await service.coachmarkSeen('home'), isTrue);
    expect(await service.coachmarkSeen('form'), isTrue);

    await service.resetCoachmarks();

    expect(await service.coachmarkSeen('home'), isFalse);
    expect(await service.coachmarkSeen('form'), isFalse);
  });

  test(
    'languageChosen defaults to false and persists true after mark',
    () async {
      expect(await service.languageChosen(), isFalse);

      await service.markLanguageChosen();

      expect(await service.languageChosen(), isTrue);
    },
  );

  test(
    'pendingPhotoTarget defaults to null, persists draft id, and clears to null',
    () async {
      expect(await service.pendingPhotoTarget(), isNull);

      await service.setPendingPhotoTarget(42);
      expect(await service.pendingPhotoTarget(), 42);

      await service.setPendingPhotoTarget(null);
      expect(await service.pendingPhotoTarget(), isNull);
    },
  );

  test('grid layout defaults to list and persists grid', () async {
    expect(await service.gridLayout(), isFalse);

    await service.setGridLayout(true);
    expect(await service.gridLayout(), isTrue);

    await service.setGridLayout(false);
    expect(await service.gridLayout(), isFalse);
  });
}
