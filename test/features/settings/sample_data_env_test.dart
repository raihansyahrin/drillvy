import '../../support/deps.dart';
import 'dart:async';

import 'package:drillvy/core/config/app_info.dart';
import 'package:drillvy/core/widgets/app_skeleton.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/pages/settings_page.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockSeeder extends Mock implements SampleDataSeeder {}

Future<void> _pump(
  WidgetTester tester, {
  required bool showSampleData,
  SampleDataSeeder? seeder,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await tester.pumpWidget(
    DepsScope(
      deps: [Dep<SampleDataSeeder>(seeder ?? _MockSeeder())],
      child: BlocProvider(
        create: (_) => SettingsCubit(SettingsService(SharedPreferencesAsync())),
        child: MaterialApp(
          theme: AppTheme.dark(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsPage(showSampleData: showSampleData),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test('sample data gate is on outside release builds', () {
    expect(AppInfo.showSampleData, !kReleaseMode);
  });

  testWidgets('settings shows Fill sample data when the gate is on', (
    tester,
  ) async {
    await _pump(tester, showSampleData: true);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    expect(find.text('Fill sample data'), findsOneWidget);
  });

  testWidgets('settings hides Fill sample data when the gate is off', (
    tester,
  ) async {
    await _pump(tester, showSampleData: false);
    expect(find.text('Fill sample data'), findsNothing);
    expect(find.text('Remove all sample data'), findsNothing);
  });

  testWidgets('sample buttons stay in place while seeding, no skeleton', (
    tester,
  ) async {
    final seeder = _MockSeeder();
    final pending = Completer<void>();
    when(seeder.seed).thenAnswer((_) => pending.future);
    await _pump(tester, showSampleData: true, seeder: seeder);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pump();
    final heightBefore = tester.getSize(find.text('Fill sample data')).height;

    await tester.tap(find.text('Fill sample data'));
    await tester.pump();

    expect(find.byType(AppSkeletonRows), findsNothing);
    expect(find.text('Fill sample data'), findsOneWidget);
    expect(find.text('Remove all sample data'), findsOneWidget);
    expect(tester.getSize(find.text('Fill sample data')).height, heightBefore);
    pending.complete();
    await tester.pump();
  });
}
