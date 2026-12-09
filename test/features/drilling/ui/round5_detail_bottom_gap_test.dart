import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/data/models/drilling_activity_model.dart';
import 'package:drillvy/features/drilling/data/repositories/drilling_repository.dart';
import 'package:drillvy/features/drilling/ui/pages/activity_form_page.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

// Round 5 item 23: no leftover gap under the last card of the detail.
class _MockRepo extends Mock implements DrillingRepository {}

class _MockSensors extends Mock implements SensorService {}

class _MockImages extends Mock implements ImageService {}

void main() {
  Future<double> gapAtEnd(WidgetTester tester, RecordStatus status) async {
    final repo = _MockRepo();
    final now = DateTime(2026, 12, 9);
    final item = DrillingActivityModel(
      id: 1,
      uuid: 'u',
      holeId: 'DH-1',
      activityDate: now,
      workStatus: WorkStatus.complete,
      photoPath: null,
      accelerometer: null,
      gyroscope: null,
      recordStatus: status,
      createdAt: now,
      updatedAt: now,
      submittedAt: status == RecordStatus.submitted ? now : null,
    );
    when(() => repo.getById(1)).thenAnswer((_) async => DataSuccess(item));
    tester.view.physicalSize = const Size(390, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<DrillingRepository>.value(value: repo),
          RepositoryProvider<SensorService>.value(value: _MockSensors()),
          RepositoryProvider<ImageService>.value(value: _MockImages()),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/activity/1',
            routes: [
              GoRoute(
                path: '/activity/:id',
                builder: (_, _) => const ActivityFormPage(id: 1),
              ),
            ],
          ),
          locale: const Locale('id'),
          theme: AppTheme.dark(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
    return 500 - tester.getRect(find.byType(PhotoPickerWidget)).bottom;
  }

  testWidgets('draft and submitted detail end space24 under the last card', (
    tester,
  ) async {
    final draft = await gapAtEnd(tester, RecordStatus.draft);
    final sent = await gapAtEnd(tester, RecordStatus.submitted);
    expect(draft, lessThanOrEqualTo(24 + 1));
    expect(sent, lessThanOrEqualTo(24 + 1));
    expect(draft, closeTo(sent, 1));
  });
}
