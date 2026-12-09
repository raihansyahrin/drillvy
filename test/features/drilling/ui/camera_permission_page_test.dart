import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/camera_permission_sheet.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _MockDrillingRepository extends Mock implements DrillingRepository {}

class _MockSensorService extends Mock implements SensorService {}

class _MockImageService extends Mock implements ImageService {}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  final en = lookupAppLocalizations(const Locale('en'));

  Future<void> pumpFormAndTapCamera(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/activity/new',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/activity/new',
          builder: (context, state) => const ActivityFormPage(),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.ancestor(
        of: find.text(en.takePicture),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(en.camera),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUpAll(() {
    registerFallbackValue(ImageSource.camera);
  });

  setUp(() {
    repo = _MockDrillingRepository();
    sensors = _MockSensorService();
    images = _MockImageService();

    when(
      () => repo.findDuplicate(
        holeId: any(named: 'holeId'),
        activityDate: any(named: 'activityDate'),
        excludeId: any(named: 'excludeId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.pick(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => images.requestCamera(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(() => images.openSettings()).thenAnswer((_) async => true);
  });

  group('camera not yet allowed', () {
    setUp(() {
      when(
        () => images.cameraStatus(),
      ).thenAnswer((_) async => PermissionStatus.denied);
    });

    testWidgets(
      'first camera tap shows the explanation sheet with one Continue button',
      (tester) async {
        await pumpFormAndTapCamera(tester);

        expect(find.byType(CameraPermissionSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CameraPermissionSheet),
            matching: find.byType(AppIcon),
          ),
          findsWidgets,
        );
        expect(find.text(en.cameraRationale), findsOneWidget);
        expect(find.text(en.continueLabel), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(CameraPermissionSheet),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(CameraPermissionSheet),
            matching: find.byType(FilledButton),
          ),
          findsOneWidget,
        );
        expect(find.text(en.openSettings), findsNothing);
        verifyNever(() => images.pick(any()));
        verifyNever(() => images.requestCamera());
      },
    );

    testWidgets('tapping Continue asks for camera permission once', (
      tester,
    ) async {
      await pumpFormAndTapCamera(tester);

      await tester.tap(find.text(en.continueLabel));
      await tester.pumpAndSettle();

      verify(() => images.requestCamera()).called(1);
      expect(find.byType(CameraPermissionSheet), findsNothing);
    });

    testWidgets(
      'granting permission on the explanation sheet opens the camera',
      (tester) async {
        await pumpFormAndTapCamera(tester);

        await tester.tap(find.text(en.continueLabel));
        await tester.pumpAndSettle();

        verify(() => images.pick(ImageSource.camera)).called(1);
      },
    );

    testWidgets('declining permission does not open the camera', (
      tester,
    ) async {
      when(
        () => images.requestCamera(),
      ).thenAnswer((_) async => PermissionStatus.denied);
      await pumpFormAndTapCamera(tester);

      await tester.tap(find.text(en.continueLabel));
      await tester.pumpAndSettle();

      verifyNever(() => images.pick(any()));
    });

    testWidgets(
      'permanent denial from request shows the blocked Open Settings screen',
      (tester) async {
        when(
          () => images.requestCamera(),
        ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);
        await pumpFormAndTapCamera(tester);

        await tester.tap(find.text(en.continueLabel));
        await tester.pumpAndSettle();

        expect(find.byType(CameraPermissionSheet), findsOneWidget);
        expect(find.text(en.cameraBlocked), findsOneWidget);
        expect(find.text(en.openSettings), findsOneWidget);
        verifyNever(() => images.pick(any()));

        await tester.tap(find.text(en.openSettings));
        await tester.pumpAndSettle();

        verify(() => images.openSettings()).called(1);

        await tester.tap(find.text(en.closeAction));
        await tester.pumpAndSettle();

        expect(find.byType(CameraPermissionSheet), findsNothing);
      },
    );
  });

  group('camera already allowed', () {
    testWidgets('granted permission opens the camera without the explanation', (
      tester,
    ) async {
      when(
        () => images.cameraStatus(),
      ).thenAnswer((_) async => PermissionStatus.granted);

      await pumpFormAndTapCamera(tester);

      expect(find.byType(CameraPermissionSheet), findsNothing);
      verify(() => images.pick(ImageSource.camera)).called(1);
      verifyNever(() => images.requestCamera());
    });
  });

  group('camera blocked in settings', () {
    setUp(() {
      when(
        () => images.cameraStatus(),
      ).thenAnswer((_) async => PermissionStatus.permanentlyDenied);
    });

    testWidgets('permanently denied shows the blocked explanation', (
      tester,
    ) async {
      await pumpFormAndTapCamera(tester);

      expect(find.byType(CameraPermissionSheet), findsOneWidget);
      expect(find.text(en.cameraBlocked), findsOneWidget);
      expect(find.text(en.openSettings), findsOneWidget);
      expect(find.text(en.continueLabel), findsNothing);
      verifyNever(() => images.pick(any()));
    });

    testWidgets('Open Settings calls the system settings once', (tester) async {
      await pumpFormAndTapCamera(tester);

      await tester.tap(find.text(en.openSettings));
      await tester.pumpAndSettle();

      verify(() => images.openSettings()).called(1);
      verifyNever(() => images.requestCamera());
    });
  });

  group('camera permission sheet', () {
    late List<PermissionStatus?> results;

    Future<void> pumpHost(
      WidgetTester tester, {
      required bool permanentlyDenied,
      ThemeData? theme,
      Size size = const Size(390, 844),
      double textScale = 1,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        RepositoryProvider<ImageService>.value(
          value: images,
          child: MaterialApp(
            theme: theme ?? AppTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      final status = await showCameraPermissionSheet(
                        context,
                        permanentlyDenied: permanentlyDenied,
                      );
                      results.add(status);
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    setUp(() {
      results = [];
    });

    testWidgets(
      'not blocked: shows rationale and Continue, then pops the status',
      (tester) async {
        when(
          () => images.requestCamera(),
        ).thenAnswer((_) async => PermissionStatus.granted);
        await pumpHost(tester, permanentlyDenied: false);

        expect(find.text(en.cameraRationale), findsOneWidget);
        expect(find.text(en.continueLabel), findsOneWidget);
        expect(find.text(en.closeAction), findsNothing);

        await tester.tap(find.text(en.continueLabel));
        await tester.pumpAndSettle();

        verify(() => images.requestCamera()).called(1);
        expect(find.byType(CameraPermissionSheet), findsNothing);
        expect(results, [PermissionStatus.granted]);
      },
    );

    testWidgets(
      'blocked: shows blocked text and Open settings without popping',
      (tester) async {
        await pumpHost(tester, permanentlyDenied: true);

        expect(find.text(en.cameraBlocked), findsOneWidget);
        expect(find.text(en.openSettings), findsOneWidget);
        expect(find.text(en.closeAction), findsOneWidget);

        await tester.tap(find.text(en.openSettings));
        await tester.pumpAndSettle();

        verify(() => images.openSettings()).called(1);
        verifyNever(() => images.requestCamera());
        expect(find.byType(CameraPermissionSheet), findsOneWidget);
        expect(results, isEmpty);
      },
    );

    testWidgets('swipe-down dismiss returns null and the form shows no error', (
      tester,
    ) async {
      await pumpHost(tester, permanentlyDenied: false);

      await tester.fling(
        find.byType(CameraPermissionSheet),
        const Offset(0, 600),
        2000,
      );
      await tester.pumpAndSettle();

      expect(find.byType(CameraPermissionSheet), findsNothing);
      expect(results, [null]);
      verifyNever(() => images.requestCamera());
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('no overflow at 320 dp with 200% text, not blocked', (
      tester,
    ) async {
      await pumpHost(
        tester,
        permanentlyDenied: false,
        size: const Size(320, 640),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text(en.continueLabel), findsOneWidget);
    });

    testWidgets('no overflow at 320 dp with 200% text, blocked', (
      tester,
    ) async {
      await pumpHost(
        tester,
        permanentlyDenied: true,
        size: const Size(320, 640),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(find.text(en.openSettings), findsOneWidget);
      expect(find.text(en.closeAction), findsOneWidget);
    });

    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      testWidgets('renders in ${theme.brightness.name} theme', (tester) async {
        await pumpHost(tester, permanentlyDenied: true, theme: theme);

        expect(find.byType(CameraPermissionSheet), findsOneWidget);
        expect(find.text(en.camera), findsOneWidget);
        expect(find.text(en.cameraBlocked), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
