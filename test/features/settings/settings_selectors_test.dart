import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/widgets/language_selector_widget.dart';
import 'package:drillvy/features/settings/ui/widgets/theme_selector_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockSettingsService extends Mock implements SettingsService {}

void main() {
  late _MockSettingsService service;
  late SettingsCubit cubit;

  setUpAll(() => registerFallbackValue(ThemeMode.system));

  setUp(() {
    service = _MockSettingsService();
    when(() => service.setThemeMode(any())).thenAnswer((_) async {});
    when(() => service.setLocale(any())).thenAnswer((_) async {});
    cubit = SettingsCubit(service);
  });

  tearDown(() => cubit.close());

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    BlocProvider<SettingsCubit>.value(
      value: cubit,
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      ),
    ),
  );

  testWidgets('tapping the chosen theme saves it again', (tester) async {
    // Built at run time on purpose: a const widget never runs its constructor.
    // ignore: prefer_const_constructors
    await pump(tester, ThemeSelectorWidget());

    await tester.tap(find.byType(ThemeSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('System'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => service.setThemeMode(ThemeMode.system)).called(1);
  });

  testWidgets('tapping another theme selects it', (tester) async {
    // Built at run time on purpose: a const widget never runs its constructor.
    // ignore: prefer_const_constructors
    await pump(tester, ThemeSelectorWidget());

    await tester.tap(find.byType(ThemeSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Dark'),
      ),
    );
    await tester.pumpAndSettle();

    expect(cubit.state.themeMode, ThemeMode.dark);
    expect(
      find.descendant(
        of: find.byType(ThemeSelectorWidget),
        matching: find.text('Dark'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping the chosen language saves it again', (tester) async {
    // Built at run time on purpose: a const widget never runs its constructor.
    // ignore: prefer_const_constructors
    await pump(tester, LanguageSelectorWidget());

    await tester.tap(find.byType(LanguageSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('System'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => service.setLocale(null)).called(1);
  });

  testWidgets('tapping another language selects it', (tester) async {
    // Built at run time on purpose: a const widget never runs its constructor.
    // ignore: prefer_const_constructors
    await pump(tester, LanguageSelectorWidget());

    await tester.tap(find.byType(LanguageSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('English'),
      ),
    );
    await tester.pumpAndSettle();

    expect(cubit.state.locale, const Locale('en'));
    expect(
      find.descendant(
        of: find.byType(LanguageSelectorWidget),
        matching: find.text('English'),
      ),
      findsOneWidget,
    );
  });
}
