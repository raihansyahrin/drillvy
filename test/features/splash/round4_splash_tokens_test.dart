import 'dart:async';
import 'dart:math' as math;

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/splash/animated_splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 4 palette and type (law v3 S1, S2) and full-screen splash glow (C19).

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a);
  final lb = _lum(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('dark palette follows the Strava-like tokens', () {
    const t = AppTokens.dark;
    expect(t.primary, const Color(0xFFE8541A));
    expect(t.surface, const Color(0xFF000000));
    expect(t.surfaceRaised, const Color(0xFF141414));
    expect(t.fieldFill, const Color(0xFF1F1F1F));
    expect(t.textPrimary, const Color(0xFFFFFFFF));
    expect(t.textSecondary, const Color(0xFFB3B3B3));
    expect(t.onPrimary, const Color(0xFF000000));
    expect(t.draftAccent, const Color(0xFFE8541A));
    expect(t.submittedAccent, const Color(0xFF8FE3A8));
  });

  test('light palette follows the Strava-like tokens', () {
    const t = AppTokens.light;
    expect(t.primary, const Color(0xFFE8541A));
    expect(t.surface, const Color(0xFFFFFFFF));
    expect(t.surfaceRaised, const Color(0xFFF7F7FA));
    expect(t.fieldFill, const Color(0xFFECECF1));
    expect(t.textPrimary, const Color(0xFF242428));
    expect(t.textSecondary, const Color(0xFF4A4A55));
    expect(t.draftAccent, const Color(0xFFC23A00));
    expect(t.submittedAccent, const Color(0xFF17703F));
  });

  test('orange pairs meet 4.5:1 contrast', () {
    expect(
      contrast(AppTokens.dark.onPrimary, AppTokens.dark.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppTokens.light.draftAccent, AppTokens.light.surfaceRaised),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('theme uses PlusJakartaSans as the only family', () {
    expect(AppTheme.fontFamily, 'PlusJakartaSans');
    expect(AppTheme.dark().textTheme.bodyMedium?.fontFamily, 'PlusJakartaSans');
    expect(
      AppTheme.light().textTheme.titleLarge?.fontFamily,
      'PlusJakartaSans',
    );
  });

  testWidgets('splash background is a full-screen radial glow', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ready = Completer<void>();
    addTearDown(() {
      if (!ready.isCompleted) ready.complete();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: AnimatedSplashPage(ready: ready.future, onDone: () {}),
      ),
    );
    await tester.pump();

    final glow = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).gradient is RadialGradient,
    );
    expect(glow, findsWidgets);
    final size = tester.getSize(glow.first);
    expect(size, const Size(390, 844));
  });
}
