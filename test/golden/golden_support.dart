import 'dart:io';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Phone and tablet sizes used by every golden. Sizes are logical dp.
class GoldenDevice {
  const GoldenDevice(this.name, this.width, this.height, this.dpr);

  final String name;
  final double width;
  final double height;
  final double dpr;
}

const galaxyA50 = GoldenDevice('galaxy_a50', 411, 890, 2.625);
const iphoneSe = GoldenDevice('iphone_se', 375, 667, 2);
const ipadPro11 = GoldenDevice('ipad_pro_11', 834, 1194, 2);
const tabletLandscape = GoldenDevice('tablet_landscape', 1194, 834, 2);
const phoneLandscape = GoldenDevice('phone_landscape', 890, 411, 2.625);

/// Every golden runs on all of these.
const goldenDevices = [
  galaxyA50,
  iphoneSe,
  ipadPro11,
  tabletLandscape,
  phoneLandscape,
];

/// Uses a real size and pixel ratio. The view resets after each test.
void setGoldenDevice(WidgetTester tester, GoldenDevice device) {
  tester.view.physicalSize = Size(
    device.width * device.dpr,
    device.height * device.dpr,
  );
  tester.view.devicePixelRatio = device.dpr;
  addTearDown(tester.view.reset);
}

/// Loads the app font under the family name that AppTheme uses.
/// flutter_test draws squares for text unless a font is registered.
/// Reads synchronously: async file IO does not finish inside a FakeAsync test.
Future<void> loadAppFonts() async {
  final loader = FontLoader(AppTheme.fontFamily);
  for (final file in ['Regular', 'Medium', 'Bold']) {
    final bytes = File(
      'assets/fonts/PlusJakartaSans-$file.ttf',
    ).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

/// Names a golden file as goldens/screen_device_theme.png.
String goldenName(String screen, GoldenDevice device, Brightness theme) =>
    'goldens/${screen}_${device.name}_${theme == Brightness.dark ? 'dark' : 'light'}.png';

ThemeData themeFor(Brightness brightness) =>
    brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light();

/// Builds a MaterialApp.router with the app theme and localizations.
Widget goldenRouterApp({
  required GoRouter router,
  required Brightness brightness,
  required Locale locale,
}) {
  return MaterialApp.router(
    debugShowCheckedModeBanner: false,
    routerConfig: router,
    theme: themeFor(brightness),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
  );
}

/// Pumps frames for a fixed time. Avoids pumpAndSettle, which can hang on
/// the autosave timers of the form page.
Future<void> settleFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
}
