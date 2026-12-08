import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _extractAndroidLocales(String xml) => RegExp(
  r'''<locale\b[^>]*\bandroid:name\s*=\s*["']([^"']+)["']''',
).allMatches(xml).map((match) => match.group(1)!).toSet();

Set<String> _extractBundleLocalizations(String plist) {
  final arrayMatch = RegExp(
    r'<key>\s*CFBundleLocalizations\s*</key>\s*<array>([\s\S]*?)</array>',
  ).firstMatch(plist);
  if (arrayMatch == null) return const <String>{};
  return RegExp(
    r'<string>\s*([^<\s]+)\s*</string>',
  ).allMatches(arrayMatch.group(1)!).map((match) => match.group(1)!).toSet();
}

void main() {
  test('Android manifest excludes internet and location permissions', () {
    final manifestFile = File('android/app/src/main/AndroidManifest.xml');
    expect(manifestFile.existsSync(), isTrue);

    final manifest = manifestFile.readAsStringSync();
    expect(manifest, isNot(contains('android.permission.INTERNET')));
    expect(
      manifest,
      isNot(contains('android.permission.ACCESS_FINE_LOCATION')),
    );
    expect(
      manifest,
      isNot(contains('android.permission.ACCESS_COARSE_LOCATION')),
    );
  });

  test('Android locales configuration lists English and Indonesian', () {
    final localesFile = File('android/app/src/main/res/xml/locales_config.xml');
    expect(localesFile.existsSync(), isTrue);

    final locales = _extractAndroidLocales(localesFile.readAsStringSync());
    expect(locales, containsAll(<String>['en', 'id']));
  });

  test('iOS Info.plist bundle localizations list English and Indonesian', () {
    final plistFile = File('ios/Runner/Info.plist');
    expect(plistFile.existsSync(), isTrue);

    final localizations = _extractBundleLocalizations(
      plistFile.readAsStringSync(),
    );
    expect(localizations, containsAll(<String>['en', 'id']));
  });
}
