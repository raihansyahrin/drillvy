import 'dart:io';

import 'package:drift/native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The table classes are a design-time DSL for the code generator. Calling a
  // column getter at runtime is refused, so each one must fail loudly instead
  // of returning a half-built column.
  test('the activity table columns are only usable by the code generator', () {
    final table = DrillingActivities();
    final getters = <Object? Function()>[
      () => table.id,
      () => table.uuid,
      () => table.holeId,
      () => table.activityDate,
      () => table.workStatus,
      () => table.recordStatus,
      () => table.photoPath,
      () => table.createdAt,
      () => table.updatedAt,
      () => table.submittedAt,
    ];

    for (final getter in getters) {
      expect(getter, throwsUnsupportedError);
    }
    expect(table.customConstraints, hasLength(3));
  });

  test('the sensor table columns are only usable by the code generator', () {
    final table = SensorReadings();
    final getters = <Object? Function()>[
      () => table.id,
      () => table.activityId,
      () => table.sensor,
      () => table.x,
      () => table.y,
      () => table.z,
      () => table.stdDev,
      () => table.capturedAt,
      () => table.uniqueKeys,
    ];

    for (final getter in getters) {
      expect(getter, throwsUnsupportedError);
    }
    expect(table.customConstraints, hasLength(1));
  });

  test('a database opened on the device keeps its rows on disk', () async {
    final directory = await Directory.systemTemp.createTemp('app_db_');
    addTearDown(() => directory.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => directory.path,
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          ),
    );

    final first = AppDatabase.open();
    await first.customStatement(
      "INSERT INTO drilling_activities (uuid, hole_id, record_status, "
      "created_at, updated_at) VALUES ('u1', 'DH-1', 'draft', 1, 1)",
    );
    await first.close();
    final second = AppDatabase.open();
    addTearDown(second.close);

    final rows = await second.select(second.drillingActivities).get();

    expect(rows.single.holeId, 'DH-1');
  });

  test('a new database reports schema version one', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    expect(db.schemaVersion, 1);
    expect(await db.select(db.drillingActivities).get(), isEmpty);
  });
}
