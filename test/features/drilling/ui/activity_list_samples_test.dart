import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/settings/data/sample_data_seeder.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockImageService extends Mock implements ImageService {}

void main() {
  late AppDatabase db;
  late DrillingRepository repo;
  final en = lookupAppLocalizations(const Locale('en'));

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DrillingRepository(db);
  });

  Future<void> pump(WidgetTester tester, {SampleDataSeeder? seeder}) async {
    final images = _MockImageService();
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<ImageService>.value(value: images),
          if (seeder != null)
            RepositoryProvider<SampleDataSeeder>.value(value: seeder),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<DraftListCubit>(
              create: (_) => DraftListCubit(repo, images)..start(),
            ),
            BlocProvider<SubmittedListCubit>(
              create: (_) => SubmittedListCubit(repo, images)..start(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: GoRouter(
              routes: [
                GoRoute(path: '/', builder: (_, _) => const HomePage()),
                GoRoute(
                  path: '/settings',
                  builder: (_, _) =>
                      const Scaffold(body: Text('settings page')),
                ),
              ],
            ),
            theme: AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('load samples on an empty list adds the sample drafts', (
    tester,
  ) async {
    await pump(
      tester,
      seeder: SampleDataSeeder(repo, (name) async => '/tmp/$name'),
    );

    await tester.tap(find.text(en.loadSamples));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(find.text('DH-104'), findsOneWidget);
    expect(find.text(en.loadSamples), findsNothing);
  });

  testWidgets('load samples without a seeder opens settings', (tester) async {
    await pump(tester);

    await tester.tap(find.text(en.loadSamples));
    await tester.pumpAndSettle();

    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('the sent tab on an empty list offers no sample action', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text(en.tabOnline));
    await tester.pumpAndSettle();

    expect(find.text(en.emptyOnline), findsOneWidget);
    expect(find.text(en.loadSamples), findsNothing);
  });
}
