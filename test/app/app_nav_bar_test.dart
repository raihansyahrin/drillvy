import 'dart:ui' show Tristate;

import 'package:drillvy/app/app_nav_bar.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _RecordingNavigatorObserver extends NavigatorObserver {
  int changes = 0;

  void reset() {
    changes = 0;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    changes += 1;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    changes += 1;
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    changes += 1;
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    changes += 1;
  }
}

void main() {
  Future<void> pumpNavBar(
    WidgetTester tester, {
    required AppNavDestination current,
    Locale locale = const Locale('en'),
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: theme ?? AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: const SizedBox.shrink(),
          bottomNavigationBar: AppNavBar(current: current),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders exactly 2 keyed items and no Text widget', (
    tester,
  ) async {
    await pumpNavBar(tester, current: AppNavDestination.home);

    expect(find.byType(AppNavBar), findsOneWidget);
    expect(find.byKey(const Key('nav-home')), findsOneWidget);
    expect(find.byKey(const Key('nav-settings')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppNavBar),
        matching: find.byType(Icon),
      ),
      findsNWidgets(2),
    );
    expect(
      find.descendant(
        of: find.byType(AppNavBar),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('each nav item has at least 48x48 dp hit area', (tester) async {
    await pumpNavBar(tester, current: AppNavDestination.home);

    final homeSize = tester.getSize(find.byKey(const Key('nav-home')));
    final settingsSize = tester.getSize(find.byKey(const Key('nav-settings')));

    expect(homeSize.width, greaterThanOrEqualTo(48));
    expect(homeSize.height, greaterThanOrEqualTo(48));
    expect(settingsSize.width, greaterThanOrEqualTo(48));
    expect(settingsSize.height, greaterThanOrEqualTo(48));
  });

  testWidgets('exposes button and selected semantics in English', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpNavBar(
      tester,
      current: AppNavDestination.home,
      locale: const Locale('en'),
    );

    final homeFinder = find.bySemanticsLabel('Home');
    final settingsFinder = find.bySemanticsLabel('Settings');
    expect(homeFinder, findsOneWidget);
    expect(settingsFinder, findsOneWidget);

    final homeFlags =
        tester.getSemantics(homeFinder).getSemanticsData().flagsCollection;
    final settingsFlags =
        tester.getSemantics(settingsFinder).getSemanticsData().flagsCollection;
    expect(homeFlags.isButton, isTrue);
    expect(homeFlags.isSelected, Tristate.isTrue);
    expect(settingsFlags.isButton, isTrue);
    expect(settingsFlags.isSelected, isNot(Tristate.isTrue));
    handle.dispose();
  });

  testWidgets('exposes button and selected semantics in Indonesian', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpNavBar(
      tester,
      current: AppNavDestination.settings,
      locale: const Locale('id'),
    );

    final homeFinder = find.bySemanticsLabel('Beranda');
    final settingsFinder = find.bySemanticsLabel('Pengaturan');
    expect(homeFinder, findsOneWidget);
    expect(settingsFinder, findsOneWidget);

    final homeFlags =
        tester.getSemantics(homeFinder).getSemanticsData().flagsCollection;
    final settingsFlags =
        tester.getSemantics(settingsFinder).getSemanticsData().flagsCollection;
    expect(homeFlags.isButton, isTrue);
    expect(homeFlags.isSelected, isNot(Tristate.isTrue));
    expect(settingsFlags.isButton, isTrue);
    expect(settingsFlags.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('selected state changes icon glyph and semantics, not color only', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await pumpNavBar(
      tester,
      current: AppNavDestination.home,
      theme: AppTheme.light(),
    );
    final homeSelectedIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.byType(Icon),
      ),
    );
    final settingsUnselectedIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const Key('nav-settings')),
        matching: find.byType(Icon),
      ),
    );

    await pumpNavBar(
      tester,
      current: AppNavDestination.settings,
      theme: AppTheme.dark(),
    );
    final homeUnselectedIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.byType(Icon),
      ),
    );
    final settingsSelectedIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const Key('nav-settings')),
        matching: find.byType(Icon),
      ),
    );

    expect(
      homeSelectedIcon.icon,
      anyOf(Icons.home_rounded, Icons.home),
    );
    expect(homeUnselectedIcon.icon, Icons.home_outlined);
    expect(homeSelectedIcon.icon, isNot(homeUnselectedIcon.icon));

    expect(settingsSelectedIcon.icon, Icons.settings);
    expect(settingsUnselectedIcon.icon, Icons.settings_outlined);
    expect(settingsSelectedIcon.icon, isNot(settingsUnselectedIcon.icon));
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets(
    'tapping the other item navigates and tapping current does nothing',
    (tester) async {
      final observer = _RecordingNavigatorObserver();
      final router = GoRouter(
        observers: [observer],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: Text('page-home'),
              bottomNavigationBar: AppNavBar(current: AppNavDestination.home),
            ),
          ),
          GoRoute(
            path: '/settings',
            builder: (_, _) => const Scaffold(
              body: Text('page-settings'),
              bottomNavigationBar: AppNavBar(
                current: AppNavDestination.settings,
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('page-home'), findsOneWidget);
      observer.reset();

      await tester.tap(find.byKey(const Key('nav-home')));
      await tester.pumpAndSettle();
      expect(find.text('page-home'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(observer.changes, 0);

      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text('page-settings'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/settings');

      observer.reset();
      await tester.tap(find.byKey(const Key('nav-settings')));
      await tester.pumpAndSettle();
      expect(find.text('page-settings'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/settings');
      expect(observer.changes, 0);

      await tester.tap(find.byKey(const Key('nav-home')));
      await tester.pumpAndSettle();
      expect(find.text('page-home'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/');
    },
  );
}
