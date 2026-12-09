import 'package:drillvy/core/config/app_env.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockSeeder extends Mock implements SampleDataSeeder {}

AppEnv _env(String name, {required bool debug}) =>
    AppEnv(name: name, appNameSuffix: '', showDebugTools: debug);

Future<void> _pump(WidgetTester tester, AppEnv env) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await tester.pumpWidget(
    RepositoryProvider<SampleDataSeeder>.value(
      value: _MockSeeder(),
      child: BlocProvider(
        create: (_) => SettingsCubit(SettingsService(SharedPreferencesAsync())),
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(env: env),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test('only dev allows sample data', () {
    expect(_env('dev', debug: true).allowSampleData, isTrue);
    expect(_env('staging', debug: true).allowSampleData, isFalse);
    expect(_env('prod', debug: false).allowSampleData, isFalse);
  });

  testWidgets('settings shows Fill sample data in dev', (tester) async {
    await _pump(tester, _env('dev', debug: true));
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(find.text('Fill sample data'), findsOneWidget);
  });

  for (final name in ['staging', 'prod']) {
    testWidgets('settings hides Fill sample data in $name', (tester) async {
      await _pump(tester, _env(name, debug: name != 'prod'));
      expect(find.text('Fill sample data'), findsNothing);
      expect(find.text('Show guide again'), findsOneWidget);
    });
  }
}
