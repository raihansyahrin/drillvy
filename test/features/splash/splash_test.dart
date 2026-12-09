import 'dart:async';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/splash/animated_splash_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// D6: animated in-app splash.
// Symbol = an Image; word = Semantics label 'Drillvy' (letters are separate Texts).

void main() {
  Future<void> pumpSplash(
    WidgetTester tester, {
    required Future<void> ready,
    required VoidCallback onDone,
    bool disableAnimations = false,
    ThemeData? theme,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
          ),
          child: child!,
        ),
        home: AnimatedSplashPage(ready: ready, onDone: onDone),
      ),
    );
  }

  testWidgets('shows the symbol and the Drillvy word on a gradient', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final gate = Completer<void>();
    await pumpSplash(tester, ready: gate.future, onDone: () {});
    await tester.pump(const Duration(milliseconds: 1000));

    expect(find.byType(Image), findsOneWidget);
    expect(find.bySemanticsLabel('Drillvy'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).gradient != null,
      ),
      findsWidgets,
    );
    gate.complete();
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('ready early: waits for 700 ms, finishes by 1200 ms, once', (
    tester,
  ) async {
    var done = 0;
    await pumpSplash(
      tester,
      ready: Future<void>.value(),
      onDone: () => done++,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 600)); // 1200 ms
    expect(done, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(done, 1);
  });

  testWidgets('ready late: ends right when bootstrap is ready', (tester) async {
    var done = 0;
    final gate = Completer<void>();
    await pumpSplash(tester, ready: gate.future, onDone: () => done++);
    await tester.pump(const Duration(milliseconds: 2000));
    expect(done, 0);
    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
  });

  testWidgets('bootstrap failure does not block the splash', (tester) async {
    var done = 0;
    await pumpSplash(
      tester,
      ready: Future<void>.delayed(
        Duration.zero,
        () => throw StateError('bootstrap failed'),
      ),
      onDone: () => done++,
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disableAnimations shows the final frame for 300 ms then goes on', (
    tester,
  ) async {
    var done = 0;
    await pumpSplash(
      tester,
      ready: Future<void>.value(),
      onDone: () => done++,
      disableAnimations: true,
    );
    await tester.pump();
    expect(find.text('D'), findsOneWidget);
    expect(find.text('y'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(done, 0);
    await tester.pump(const Duration(milliseconds: 200)); // 400 ms
    expect(done, 1);
  });

  testWidgets('tap skips the animation', (tester) async {
    var done = 0;
    await pumpSplash(
      tester,
      ready: Future<void>.value(),
      onDone: () => done++,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(done, 0);
    await tester.tap(find.byType(AnimatedSplashPage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(done, 1);
  });

  for (final theme in {'dark': AppTheme.dark(), 'light': AppTheme.light()}.entries) {
    testWidgets('no overflow at 320 dp (${theme.key})', (tester) async {
      final gate = Completer<void>();
      await pumpSplash(
        tester,
        ready: gate.future,
        onDone: () {},
        theme: theme.value,
        size: const Size(320, 480),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      expect(tester.takeException(), isNull);
      gate.complete();
      await tester.pumpAndSettle();
    });
  }
}
