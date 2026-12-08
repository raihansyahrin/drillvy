import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/internal/export_schema.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:drillvy/core/database/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('schema v1 matches the dumped schema', () async {
    final dumped =
        jsonDecode(
              File(
                'drift_schemas/default/schema_v1_statements.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    final actual = await SchemaExporter(
      AppDatabase.new,
    ).collectOnCreateStatements();

    expect(dumped['version'], 1);
    expect(actual, dumped['statements']);
  });

  test('schema v1 passes Drift migration verification', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(1);
    final db = AppDatabase(schema.newConnection());

    try {
      await verifier.migrateAndValidate(db, 1);
    } finally {
      await db.close();
      schema.close();
    }
  });
}
