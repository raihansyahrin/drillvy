import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/core/theme/app_tokens.dart';
import 'package:drillvy/core/widgets/app_widgets.dart';
import 'package:drillvy/features/drilling/data/models/activity_draft_model.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/models/sensor_reading_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_form_cubit.dart';
import 'package:drillvy/features/drilling/ui/cubit/activity_list_cubit.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/pages/home_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/features/drilling/ui/widgets/work_status_dropdown_widget.dart';
import 'package:drillvy/features/settings/ui/cubit/settings_cubit.dart';
import 'package:drillvy/features/settings/ui/widgets/language_selector_widget.dart';
import 'package:drillvy/features/settings/ui/widgets/theme_selector_widget.dart';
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

class _MockSettingsService extends Mock implements SettingsService {}

Future<Uint8List> _createPngBytes(int width, int height) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = const Color(0xFFFC4C02),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return byteData!.buffer.asUint8List();
}

DrillingActivityModel _activity({
  required int id,
  required String holeId,
  RecordStatus status = RecordStatus.draft,
  String? photoPath,
  WorkStatus? workStatus = WorkStatus.complete,
}) {
  final now = DateTime(2026, 12, 9, 10, 30);
  return DrillingActivityModel(
    id: id,
    uuid: 'uuid-$id',
    holeId: holeId,
    activityDate: DateTime(2026, 12, 9),
    workStatus: workStatus,
    photoPath: photoPath,
    accelerometer: null,
    gyroscope: null,
    recordStatus: status,
    createdAt: now,
    updatedAt: now,
    submittedAt: status == RecordStatus.submitted ? now : null,
  );
}

void main() {
  late _MockDrillingRepository repo;
  late _MockSensorService sensors;
  late _MockImageService images;

  setUpAll(() {
    registerFallbackValue(ActivityDraftModel.empty);
    registerFallbackValue(DateTime(2026, 12, 9));
    registerFallbackValue(SensorType.accelerometer);
    registerFallbackValue(ImageSource.camera);
    registerFallbackValue(ThemeMode.system);
    registerFallbackValue(
      SensorReadingModel(
        x: 0,
        y: 0,
        z: 0,
        stdDev: 0,
        capturedAt: DateTime(2026, 12, 9),
      ),
    );
    registerFallbackValue(_activity(id: 1, holeId: 'BH-07'));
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
    when(
      () => repo.saveDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.submit(any()),
    ).thenAnswer((_) async => const DataSuccess(7));
    when(
      () => repo.deleteDraft(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(
      () => repo.restoreDraft(any()),
    ).thenAnswer((_) async => const DataSuccess(1));
    when(() => images.delete(any())).thenAnswer((_) async {});
    when(
      () => images.cameraStatus(),
    ).thenAnswer((_) async => PermissionStatus.granted);
    when(
      () => images.pick(any()),
    ).thenAnswer((_) async => const DataSuccess<String?>(null));
    when(() => sensors.isUnsteady(any(), any())).thenReturn(false);
    when(() => sensors.tilt(any())).thenReturn(const (pitchDeg: 0, rollDeg: 0));
  });

  Future<void> pumpPhotoPicker(
    WidgetTester tester, {
    required String? photoPath,
    VoidCallback? onRemove,
    ValueChanged<ImageSource>? onPickSource,
    Locale locale = const Locale('id'),
    ThemeData? theme,
    Size size = const Size(360, 780),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: theme ?? AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PhotoPickerWidget(
              photoPath: photoPath,
              pickingPhoto: false,
              readOnly: false,
              onPickSource: onPickSource ?? (_) {},
              onRemove: onRemove,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    if (photoPath != null) {
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    } else {
      await tester.pumpAndSettle();
    }
  }

  Future<void> pumpStatusDropdown(
    WidgetTester tester, {
    required WorkStatus? value,
    required ValueChanged<WorkStatus> onChanged,
    Locale locale = const Locale('id'),
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        theme: theme ?? AppTheme.dark(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: WorkStatusDropdownWidget(
              value: value,
              readOnly: false,
              onChanged: onChanged,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpForm(
    WidgetTester tester, {
    int? activityId,
    Locale locale = const Locale('id'),
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: sensors),
          RepositoryProvider<ImageService>.value(value: images),
        ],
        child: MaterialApp.router(
          locale: locale,
          theme: theme ?? AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => ActivityFormPage(id: activityId),
              ),
              GoRoute(
                path: '/camera-permission',
                builder: (_, _) =>
                    const Scaffold(body: Text('camera-permission')),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (activityId != null) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }
  }

  group('N10 Photo Preview', () {
    testWidgets(
      'portrait photo uses clamped [3/4..16/9] aspect, <= 320 height, radius 20, BoxFit.cover, cacheWidth, and leaves stored file untouched',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('n10_portrait_');
        addTearDown(() => dir.deleteSync(recursive: true));
        late Uint8List originalBytes;
        late File photoFile;
        await tester.runAsync(() async {
          originalBytes = await _createPngBytes(100, 200);
          photoFile = File('${dir.path}/portrait.png')
            ..writeAsBytesSync(originalBytes);
        });

        await pumpPhotoPicker(tester, photoPath: photoFile.path);

        final imageFinder = find.byType(Image);
        expect(imageFinder, findsOneWidget);
        final imageWidget = tester.widget<Image>(imageFinder);
        expect(imageWidget.fit, BoxFit.cover);
        expect(imageWidget.image, isA<ResizeImage>());
        final resizeImage = imageWidget.image as ResizeImage;
        expect(resizeImage.width, isNotNull);
        expect(resizeImage.width, greaterThan(0));

        final imageRect = tester.getRect(imageFinder);
        expect(imageRect.height, lessThanOrEqualTo(320.0));
        expect(imageRect.height, greaterThan(0));

        final clipFinder = find.ancestor(
          of: imageFinder,
          matching: find.byType(ClipRRect),
        );
        expect(clipFinder, findsAtLeastNWidgets(1));
        final hasRadius20 = tester
            .widgetList<ClipRRect>(clipFinder)
            .any((clip) => clip.borderRadius == BorderRadius.circular(20));
        expect(hasRadius20, isTrue);

        expect(photoFile.readAsBytesSync(), equals(originalBytes));
      },
    );

    testWidgets('landscape wide photo clamps aspect ratio to 16/9', (
      tester,
    ) async {
      final dir = Directory.systemTemp.createTempSync('n10_wide_');
      addTearDown(() => dir.deleteSync(recursive: true));
      late File photoFile;
      await tester.runAsync(() async {
        final bytes = await _createPngBytes(300, 100);
        photoFile = File('${dir.path}/wide.png')..writeAsBytesSync(bytes);
      });

      await pumpPhotoPicker(tester, photoPath: photoFile.path);

      final imageRect = tester.getRect(find.byType(Image));
      expect(imageRect.height, lessThanOrEqualTo(320.0));
      expect(imageRect.width / imageRect.height, closeTo(16 / 9, 0.06));
    });

    testWidgets(
      'tapping photo preview opens full-screen viewer with InteractiveViewer, BoxFit.contain, and >= 48 dp close button',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('n10_viewer_');
        addTearDown(() => dir.deleteSync(recursive: true));
        late File photoFile;
        await tester.runAsync(() async {
          final bytes = await _createPngBytes(120, 160);
          photoFile = File('${dir.path}/sample.png')..writeAsBytesSync(bytes);
        });

        await pumpPhotoPicker(tester, photoPath: photoFile.path);

        await tester.tap(find.byType(Image));
        await tester.pumpAndSettle();

        expect(find.byType(InteractiveViewer), findsOneWidget);
        final viewerImage = tester.widget<Image>(
          find.descendant(
            of: find.byType(InteractiveViewer),
            matching: find.byType(Image),
          ),
        );
        expect(viewerImage.fit, BoxFit.contain);

        final closeIconFinder = find.byWidgetPredicate(
          (w) => w is AppIcon && w.icon == AppIcons.xmark,
        );
        final closeFinder = find.ancestor(
          of: closeIconFinder,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is IconButton ||
                widget is GestureDetector ||
                widget is InkWell,
          ),
        );
        expect(closeFinder, findsAtLeastNWidgets(1));
        final closeSize = tester.getSize(closeFinder.first);
        expect(closeSize.width, greaterThanOrEqualTo(48));
        expect(closeSize.height, greaterThanOrEqualTo(48));

        await tester.tap(closeIconFinder.last);
        await tester.pumpAndSettle();

        expect(find.byType(InteractiveViewer), findsNothing);
      },
    );
  });

  group('N11 Photo Actions', () {
    testWidgets(
      'shows Ganti foto header pill on far right, no separate Ganti/Hapus text buttons, and top-right >= 56 dp Hapus foto x button',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('n11_actions_');
        addTearDown(() => dir.deleteSync(recursive: true));
        late File photoFile;
        await tester.runAsync(() async {
          final bytes = await _createPngBytes(120, 160);
          photoFile = File('${dir.path}/photo.png')..writeAsBytesSync(bytes);
        });

        await pumpPhotoPicker(tester, photoPath: photoFile.path);

        expect(find.text('Ganti'), findsNothing);
        expect(find.text('Hapus'), findsNothing);
        expect(find.text('Tambah foto'), findsNothing);
        expect(find.text('Ganti foto'), findsOneWidget);

        final cardRect = tester.getRect(find.byType(PhotoPickerWidget));
        final pillFinder = find.ancestor(
          of: find.text('Ganti foto'),
          matching: find.byType(AppButton),
        );
        expect(pillFinder, findsOneWidget);
        final pillRect = tester.getRect(pillFinder);
        expect(
          (cardRect.right - AppTokens.space20) - pillRect.right,
          inInclusiveRange(-1.0, 1.0),
        );

        final removeButton = find.bySemanticsLabel('Hapus foto');
        expect(removeButton, findsOneWidget);
        final removeSize = tester.getSize(removeButton);
        expect(removeSize.width, greaterThanOrEqualTo(56));
        expect(removeSize.height, greaterThanOrEqualTo(56));
        expect(
          find.descendant(
            of: removeButton,
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.xmark,
            ),
          ),
          findsOneWidget,
        );

        final previewRect = tester.getRect(find.byType(Image));
        final removeRect = tester.getRect(removeButton);
        expect(removeRect.top, lessThan(previewRect.center.dy));
        expect(removeRect.right, greaterThan(previewRect.center.dx));

        await tester.tap(pillFinder);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.text('Kamera'), findsOneWidget);
        expect(find.text('Galeri'), findsOneWidget);
      },
    );

    testWidgets('uses Change photo label in English', (tester) async {
      final dir = Directory.systemTemp.createTempSync('n11_en_');
      addTearDown(() => dir.deleteSync(recursive: true));
      late File photoFile;
      await tester.runAsync(() async {
        final bytes = await _createPngBytes(120, 160);
        photoFile = File('${dir.path}/photo.png')..writeAsBytesSync(bytes);
      });

      await pumpPhotoPicker(
        tester,
        photoPath: photoFile.path,
        locale: const Locale('en'),
      );

      expect(find.text('Change photo'), findsOneWidget);
    });
  });

  group('N12 Status Dropdown Redesign', () {
    testWidgets(
      'closed field has >= 58 dp height, field fill, hint Pilih status, Lucide chevron-down, and semantic attributes',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pumpStatusDropdown(tester, value: null, onChanged: (_) {});

        expect(find.byType(DropdownButtonFormField<WorkStatus>), findsNothing);
        expect(find.text('Pilih status'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.navArrowDown,
          ),
          findsOneWidget,
        );

        final fieldMaterial = find.descendant(
          of: find.byType(WorkStatusDropdownWidget),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Material &&
                widget.color == AppTokens.dark.fieldFillRaised &&
                widget.borderRadius ==
                    BorderRadius.circular(AppTokens.radius16),
          ),
        );
        expect(fieldMaterial, findsOneWidget);
        expect(tester.getSize(fieldMaterial).height, greaterThanOrEqualTo(58));

        final semFinder = find.descendant(
          of: find.byType(WorkStatusDropdownWidget),
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.button == true,
          ),
        );
        expect(semFinder, findsOneWidget);
        final semNode = tester.getSemantics(semFinder);
        expect(semNode.flagsCollection.isButton, isTrue);
        expect(semNode.flagsCollection.isExpanded, ui.Tristate.isFalse);
        expect(semNode.value, 'Pilih status');

        handle.dispose();
      },
    );

    testWidgets(
      'tapping opens AppBottomSheet titled Status with >= 64 dp rows, dot, Lucide check on selected item, and updates selection',
      (tester) async {
        WorkStatus? current = WorkStatus.complete;
        late StateSetter setLocalState;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('id'),
            theme: AppTheme.dark(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: StatefulBuilder(
              builder: (context, setState) {
                setLocalState = setState;
                return Scaffold(
                  body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: WorkStatusDropdownWidget(
                      value: current,
                      readOnly: false,
                      onChanged: (next) => setLocalState(() => current = next),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Selesai'), findsOneWidget);

        await tester.tap(find.byType(WorkStatusDropdownWidget));
        await tester.pumpAndSettle();

        final sheet = find.byType(BottomSheet);
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(of: sheet, matching: find.text('Status')),
          findsOneWidget,
        );

        final completeText = find.descendant(
          of: sheet,
          matching: find.text('Selesai'),
        );
        final notCompleteText = find.descendant(
          of: sheet,
          matching: find.text('Belum Selesai'),
        );
        expect(completeText, findsOneWidget);
        expect(notCompleteText, findsOneWidget);

        expect(
          find.descendant(
            of: sheet,
            matching: find.byWidgetPredicate(
              (w) => w is AppIcon && w.icon == AppIcons.check,
            ),
          ),
          findsOneWidget,
        );

        final rowFinder = find.ancestor(
          of: notCompleteText,
          matching: find.byWidgetPredicate(
            (w) => w is SizedBox || w is ConstrainedBox || w is InkWell,
          ),
        );
        final hasMin64 = rowFinder.evaluate().any(
          (e) => (e.renderObject as RenderBox).size.height >= 64,
        );
        expect(hasMin64, isTrue);

        await tester.tap(notCompleteText);
        await tester.pumpAndSettle();

        expect(current, WorkStatus.notComplete);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('Belum Selesai'), findsOneWidget);
      },
    );

    testWidgets(
      'Pengaturan theme and language selectors open AppBottomSheet instead of chip buttons',
      (tester) async {
        final settings = _MockSettingsService();
        when(() => settings.setThemeMode(any())).thenAnswer((_) async {});
        when(() => settings.setLocale(any())).thenAnswer((_) async {});

        final cubit = SettingsCubit(settings);
        addTearDown(cubit.close);

        await tester.pumpWidget(
          BlocProvider<SettingsCubit>.value(
            value: cubit,
            child: MaterialApp(
              locale: const Locale('id'),
              theme: AppTheme.dark(),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: Column(
                  children: [ThemeSelectorWidget(), LanguageSelectorWidget()],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.navArrowDown,
          ),
          findsNWidgets(2),
        );

        await tester.tap(find.byType(ThemeSelectorWidget));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('Gelap'),
          ),
        );
        await tester.pumpAndSettle();
        verify(() => settings.setThemeMode(ThemeMode.dark)).called(1);

        await tester.tap(find.byType(LanguageSelectorWidget));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text('English'),
          ),
        );
        await tester.pumpAndSettle();
        verify(() => settings.setLocale(const Locale('en'))).called(1);
      },
    );
  });

  group('N13 Delete Confirmation', () {
    testWidgets(
      'tapping trash shows AppDialog with Hole ID, Batal or outside tap cancels, Hapus deletes and shows undo snackbar, and dialog actions expose button semantics',
      (tester) async {
        final handle = tester.ensureSemantics();
        final drafts =
            StreamController<List<DrillingActivityModel>>.broadcast();
        final submitted =
            StreamController<List<DrillingActivityModel>>.broadcast();
        addTearDown(() async {
          await drafts.close();
          await submitted.close();
        });

        when(
          () => repo.watchByStatus(RecordStatus.draft),
        ).thenAnswer((_) => drafts.stream);
        when(
          () => repo.watchByStatus(RecordStatus.submitted),
        ).thenAnswer((_) => submitted.stream);

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<DrillingRepository>.value(value: repo),
              RepositoryProvider<SensorService>.value(value: sensors),
              RepositoryProvider<ImageService>.value(value: images),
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
                locale: const Locale('id'),
                theme: AppTheme.dark(),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: GoRouter(
                  routes: [
                    GoRoute(path: '/', builder: (_, _) => const HomePage()),
                    GoRoute(
                      path: '/activity/:id',
                      builder: (_, state) => ActivityFormPage(
                        id: int.parse(state.pathParameters['id']!),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(_activity(id: 7, holeId: 'BH-07')),
        );
        drafts.add([_activity(id: 7, holeId: 'BH-07')]);
        submitted.add(const []);
        await tester.pumpAndSettle();

        // Card opens the read-only detail; Hapus there opens the confirm dialog.
        await tester.tap(find.text('BH-07'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Hapus'));
        await tester.pumpAndSettle();

        expect(find.byType(AppDialog), findsOneWidget);
        expect(find.text('Hapus draf BH-07?'), findsOneWidget);
        expect(
          find.text('Draf ini akan dihapus dari perangkat.'),
          findsOneWidget,
        );
        final hapusButton = find.descendant(
          of: find.byType(AppDialog),
          matching: find.widgetWithText(AppButton, 'Hapus'),
        );
        final batalButton = find.descendant(
          of: find.byType(AppDialog),
          matching: find.widgetWithText(AppButton, 'Batal'),
        );
        expect(hapusButton, findsOneWidget);
        expect(batalButton, findsOneWidget);
        expect(
          tester.widget<AppButton>(hapusButton).variant,
          AppButtonVariant.destructive,
        );
        expect(
          tester.widget<AppButton>(batalButton).variant,
          AppButtonVariant.text,
        );
        expect(
          tester.getTopLeft(hapusButton).dy,
          lessThan(tester.getTopLeft(batalButton).dy),
        );
        expect(find.bySemanticsLabel('Hapus'), findsWidgets);
        expect(find.bySemanticsLabel('Batal'), findsWidgets);

        verifyNever(() => repo.deleteDraft(any()));

        await tester.tap(batalButton);
        await tester.pumpAndSettle();
        expect(find.byType(AppDialog), findsNothing);
        verifyNever(() => repo.deleteDraft(any()));

        await tester.tap(find.byTooltip('Hapus'));
        await tester.pumpAndSettle();
        expect(find.byType(AppDialog), findsOneWidget);
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(find.byType(AppDialog), findsNothing);
        verifyNever(() => repo.deleteDraft(any()));

        await tester.tap(find.byTooltip('Hapus'));
        await tester.pumpAndSettle();
        await tester.tap(hapusButton);
        await tester.pump();
        drafts.add(const []);
        await tester.pump(const Duration(milliseconds: 300));

        verify(() => repo.deleteDraft(7)).called(1);
        expect(find.byKey(const Key('app_snackbar')), findsOneWidget);
        expect(find.text('Urungkan'), findsOneWidget);

        handle.dispose();
      },
    );

    testWidgets(
      'photo removal shows AppDialog Hapus foto? and after confirm removes photo with NO undo snackbar',
      (tester) async {
        final dir = Directory.systemTemp.createTempSync('n13_photo_');
        addTearDown(() => dir.deleteSync(recursive: true));
        late File photoFile;
        await tester.runAsync(() async {
          final bytes = await _createPngBytes(120, 160);
          photoFile = File('${dir.path}/photo.png')..writeAsBytesSync(bytes);
        });

        when(() => repo.getById(7)).thenAnswer(
          (_) async => DataSuccess(
            _activity(id: 7, holeId: 'BH-07', photoPath: photoFile.path),
          ),
        );

        await pumpForm(tester, activityId: 7);

        expect(find.byType(Image), findsOneWidget);
        await tester.ensureVisible(find.bySemanticsLabel('Hapus foto'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Hapus foto'));
        await tester.pumpAndSettle();

        expect(find.byType(AppDialog), findsOneWidget);
        expect(find.text('Hapus foto?'), findsOneWidget);
        expect(find.text('Foto ini akan dihapus dari draf.'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byType(AppDialog),
            matching: find.widgetWithText(AppButton, 'Batal'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Hapus foto'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(AppDialog),
            matching: find.widgetWithText(AppButton, 'Hapus'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsNothing);
        expect(find.text('Ambil foto'), findsOneWidget);
        expect(find.byKey(const Key('app_snackbar')), findsNothing);
        expect(find.text('Urungkan'), findsNothing);
      },
    );
  });

  group('ActivityFormCubit.removePhoto', () {
    test(
      'clears photoPath, deletes file through ImageService, and schedules autosave',
      () async {
        when(
          () => images.pick(ImageSource.gallery),
        ).thenAnswer((_) async => const DataSuccess<String?>('/tmp/core.jpg'));

        final cubit = ActivityFormCubit(repo, sensors, images);
        addTearDown(cubit.close);

        await cubit.load(null);
        cubit.setHoleId('BH-07');
        await cubit.pickPhoto(ImageSource.gallery);
        expect(cubit.state.draft.photoPath, '/tmp/core.jpg');

        clearInteractions(repo);
        await cubit.removePhoto();

        expect(cubit.state.draft.photoPath, isNull);
        verify(() => images.delete('/tmp/core.jpg')).called(1);

        await Future<void>.delayed(
          AppLimits.autosaveDebounce + const Duration(milliseconds: 50),
        );
        verify(
          () => repo.saveDraft(
            any(
              that: isA<ActivityDraftModel>().having(
                (d) => d.photoPath,
                'photoPath',
                isNull,
              ),
            ),
          ),
        ).called(greaterThanOrEqualTo(1));
      },
    );
  });
}
