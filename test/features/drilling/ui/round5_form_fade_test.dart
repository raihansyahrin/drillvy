import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 3: bottom fade of the form (scroll-down hint).
// Law: fade is 160 dp high, its bottom colour is primary at alpha 0.18
// blended onto the surface above, and IgnorePointer stays.

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

class _MockSettingsService extends Mock implements SettingsService {}

void main() {
  late _MockDrillingRepository repo;

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
  });

  setUp(() {
    repo = _MockDrillingRepository();
    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
  });

  // The bottom fade goes from transparent to an opaque surface colour.
  Finder fadeFinder() => find.byWidgetPredicate((w) {
    if (w is! DecoratedBox) return false;
    final decoration = w.decoration;
    if (decoration is! BoxDecoration ||
        decoration.gradient is! LinearGradient) {
      return false;
    }
    final colors = (decoration.gradient! as LinearGradient).colors;
    return colors.length == 2 && colors.first.a == 0 && colors.last.a == 1;
  });

  testWidgets('scroll-down fade is 160 dp high with an orange bottom tint', (
    tester,
  ) async {
    // Short viewport so the form overflows and the scroll-down hint shows.
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: _MockSensorService()),
          RepositoryProvider<ImageService>.value(value: _MockImageService()),
          RepositoryProvider<SettingsService>.value(
            value: _MockSettingsService(),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const ActivityFormPage(id: null),
              ),
            ],
          ),
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fade = fadeFinder();
    expect(fade, findsOneWidget);
    expect(tester.getSize(fade).height, 160);

    final decoration =
        tester.widget<DecoratedBox>(fade).decoration as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    final bottom = gradient.colors.last;
    final tokens = Theme.of(
      tester.element(find.byType(ActivityFormPage)),
    ).extension<AppTokens>()!;
    final expected = Color.alphaBlend(
      tokens.primary.withValues(alpha: 0.18),
      tokens.surface,
    );
    expect(bottom.r, closeTo(expected.r, 0.02));
    expect(bottom.g, closeTo(expected.g, 0.02));
    expect(bottom.b, closeTo(expected.b, 0.02));

    expect(
      find.ancestor(of: fade, matching: find.byType(IgnorePointer)),
      findsWidgets,
    );
  });

  // R7-10: with the keyboard open, the bottom fade and scroll-down arrow sit
  // above it, so both are removed until the keyboard closes.
  testWidgets(
    'bottom fade and scroll-down arrow hide while the keyboard is open',
    (tester) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider<DrillingRepository>.value(value: repo),
            RepositoryProvider<SensorService>.value(
              value: _MockSensorService(),
            ),
            RepositoryProvider<ImageService>.value(value: _MockImageService()),
            RepositoryProvider<SettingsService>.value(
              value: _MockSettingsService(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => const ActivityFormPage(id: null),
                ),
              ],
            ),
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final en = lookupAppLocalizations(const Locale('en'));
      final arrow = find.bySemanticsLabel(en.scrollToBottom);
      expect(fadeFinder(), findsOneWidget);
      expect(arrow, findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      tester.binding.platformDispatcher.onMetricsChanged?.call();
      await tester.pumpAndSettle();
      expect(fadeFinder(), findsNothing);
      expect(arrow, findsNothing);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(fadeFinder(), findsOneWidget);
      expect(arrow, findsOneWidget);
    },
  );
}
