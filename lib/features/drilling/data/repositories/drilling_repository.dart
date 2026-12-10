import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/resources/app_failure.dart';
import '../../../../core/resources/data_state.dart';
import '../models/activity_draft_model.dart';
import '../models/drilling_activity_model.dart';
import '../models/sensor_reading_model.dart';

class DrillingRepository {
  DrillingRepository(
    this._db, {
    DateTime Function()? clock,
    String Function()? newUuid,
  }) : _clock = clock ?? DateTime.now,
       _newUuid = newUuid ?? const Uuid().v4 {
    // Open now so a later close cannot silently reopen a lazy Drift connection.
    _opened = _db
        .customSelect('SELECT 1')
        .get()
        .then<Object?>((_) => null, onError: (Object error) => error);
  }

  final AppDatabase _db;
  final DateTime Function() _clock;
  final String Function() _newUuid;
  late final Future<Object?> _opened;

  /// Completes once the initial database open attempt finishes.
  Future<void> get ready async {
    await _opened;
  }

  final Map<ActivityDraftModel, Future<DataState<int>>> _pendingSubmits =
      Map.identity();

  Stream<List<DrillingActivityModel>> watchByStatus(RecordStatus status) => _db
      .customSelect(
        'SELECT * FROM drilling_activities WHERE record_status = ? '
        'ORDER BY updated_at DESC, id DESC',
        variables: [Variable.withString(status.dbValue)],
        readsFrom: {_db.drillingActivities, _db.sensorReadings},
      )
      .watch()
      .asyncMap(_withReadings);

  Future<String?> latestHoleId() async {
    try {
      final rows = await _db
          .customSelect(
            'SELECT hole_id FROM drilling_activities '
            'ORDER BY created_at DESC, id DESC LIMIT 1',
          )
          .get();
      if (rows.isEmpty) return null;
      final value = rows.single.read<String>('hole_id').trim();
      return value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  Future<DataState<DrillingActivityModel>> getById(int id) async {
    try {
      final rows = await _db
          .customSelect(
            'SELECT * FROM drilling_activities WHERE id = ?',
            variables: [Variable.withInt(id)],
          )
          .get();
      if (rows.isEmpty) {
        return const DataFailed(AppFailure(FailureCode.notFound));
      }
      return DataSuccess((await _withReadings(rows)).single);
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.database, error));
    }
  }

  Future<DataState<int>> saveDraft(ActivityDraftModel draft) =>
      _save(draft, submit: false);

  Future<DataState<int>> submit(ActivityDraftModel draft) {
    final pending = _pendingSubmits[draft];
    if (pending != null) return pending;
    final result = _save(draft, submit: true);
    _pendingSubmits[draft] = result;
    result.whenComplete(() => _pendingSubmits.remove(draft));
    return result;
  }

  Future<DataState<int>> _save(
    ActivityDraftModel draft, {
    required bool submit,
  }) async {
    try {
      final openingError = await _opened;
      if (openingError != null) {
        return DataFailed(AppFailure(FailureCode.database, openingError));
      }
      return await _db.transaction(
        () => _saveInTransaction(draft, submit: submit),
      );
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.database, error));
    }
  }

  Future<DataState<int>> _saveInTransaction(
    ActivityDraftModel draft, {
    required bool submit,
  }) async {
    final now = _clock().millisecondsSinceEpoch;
    final holeId = draft.holeId.trim();
    final date = draft.activityDate == null
        ? null
        : _dateText(draft.activityDate!);
    final id = draft.id;
    late final int savedId;
    if (id == null) {
      savedId = await _db.customInsert(
        'INSERT INTO drilling_activities '
        '(uuid, hole_id, activity_date, work_status, record_status, '
        'photo_path, created_at, updated_at, submitted_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withString(draft.uuid ?? _newUuid()),
          Variable.withString(holeId),
          Variable<String>(date),
          Variable<String>(draft.workStatus?.dbValue),
          Variable.withString(
            submit
                ? RecordStatus.submitted.dbValue
                : RecordStatus.draft.dbValue,
          ),
          Variable<String>(draft.photoPath),
          Variable.withInt(now),
          Variable.withInt(now),
          Variable<int>(submit ? now : null),
        ],
        updates: {_db.drillingActivities},
      );
    } else {
      final changed = await _db.customUpdate(
        'UPDATE drilling_activities SET hole_id = ?, activity_date = ?, '
        'work_status = ?, photo_path = ?, updated_at = ?, '
        'record_status = ?, submitted_at = ? '
        "WHERE id = ? AND record_status = 'draft'",
        variables: [
          Variable.withString(holeId),
          Variable<String>(date),
          Variable<String>(draft.workStatus?.dbValue),
          Variable<String>(draft.photoPath),
          Variable.withInt(now),
          Variable.withString(
            submit
                ? RecordStatus.submitted.dbValue
                : RecordStatus.draft.dbValue,
          ),
          Variable<int>(submit ? now : null),
          Variable.withInt(id),
        ],
        updates: {_db.drillingActivities},
      );
      if (changed == 0) {
        return const DataFailed(AppFailure(FailureCode.notEditable));
      }
      savedId = id;
    }
    await _upsertReading(
      savedId,
      SensorType.accelerometer,
      draft.accelerometer,
    );
    await _upsertReading(savedId, SensorType.gyroscope, draft.gyroscope);
    return DataSuccess(savedId);
  }

  Future<DataState<String?>> deleteDraft(int id) async {
    try {
      return await _db.transaction(() async {
        final rows = await _db
            .customSelect(
              'SELECT photo_path, record_status FROM drilling_activities WHERE id = ?',
              variables: [Variable.withInt(id)],
            )
            .get();
        if (rows.isEmpty) {
          return const DataFailed(AppFailure(FailureCode.notFound));
        }
        if (rows.single.read<String>('record_status') != 'draft') {
          return const DataFailed(AppFailure(FailureCode.notEditable));
        }
        await _db.customUpdate(
          "DELETE FROM drilling_activities WHERE id = ? AND record_status = 'draft'",
          variables: [Variable.withInt(id)],
          updates: {_db.drillingActivities, _db.sensorReadings},
          updateKind: UpdateKind.delete,
        );
        return DataSuccess(rows.single.readNullable<String>('photo_path'));
      });
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.database, error));
    }
  }

  Future<DataState<int>> restoreDraft(DrillingActivityModel deleted) async {
    if (deleted.recordStatus != RecordStatus.draft) {
      return const DataFailed(AppFailure(FailureCode.notEditable));
    }
    try {
      return await _db.transaction(() async {
        final id = await _db.customInsert(
          'INSERT INTO drilling_activities '
          '(uuid, hole_id, activity_date, work_status, record_status, '
          'photo_path, created_at, updated_at, submitted_at) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, NULL)',
          variables: [
            Variable.withString(deleted.uuid),
            Variable.withString(deleted.holeId),
            Variable<String>(
              deleted.activityDate == null
                  ? null
                  : _dateText(deleted.activityDate!),
            ),
            Variable<String>(deleted.workStatus?.dbValue),
            Variable.withString(RecordStatus.draft.dbValue),
            Variable<String>(deleted.photoPath),
            Variable.withInt(deleted.createdAt.millisecondsSinceEpoch),
            Variable.withInt(deleted.updatedAt.millisecondsSinceEpoch),
          ],
          updates: {_db.drillingActivities},
        );
        await _upsertReading(
          id,
          SensorType.accelerometer,
          deleted.accelerometer,
        );
        await _upsertReading(id, SensorType.gyroscope, deleted.gyroscope);
        return DataSuccess(id);
      });
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.database, error));
    }
  }

  Future<DrillingActivityModel?> findDuplicate({
    required String holeId,
    required DateTime activityDate,
    int? excludeId,
  }) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM drilling_activities '
          'WHERE lower(trim(hole_id)) = lower(?) AND activity_date = ? '
          'AND (? IS NULL OR id != ?) ORDER BY updated_at DESC, id DESC LIMIT 1',
          variables: [
            Variable.withString(holeId.trim()),
            Variable.withString(_dateText(activityDate)),
            Variable<int>(excludeId),
            Variable<int>(excludeId),
          ],
        )
        .get();
    if (rows.isEmpty) return null;
    return (await _withReadings(rows)).single;
  }

  Future<Set<String>> allPhotoPaths() async {
    final rows = await _db
        .customSelect(
          'SELECT photo_path FROM drilling_activities WHERE photo_path IS NOT NULL',
        )
        .get();
    return rows.map((row) => row.read<String>('photo_path')).toSet();
  }

  Future<void> insertSamples(
    List<ActivityDraftModel> drafts, {
    required int submitCount,
  }) async {
    if (submitCount < 0 || submitCount > drafts.length) {
      throw RangeError.range(submitCount, 0, drafts.length);
    }
    await _db.transaction(() async {
      for (var index = 0; index < drafts.length; index++) {
        final result = await _saveInTransaction(
          drafts[index],
          submit: index < submitCount,
        );
        if (result is DataFailed<int>) throw result.failure;
      }
    });
  }

  /// Deletes every activity whose uuid starts with `sample-` (drafts and
  /// submitted) and their sensor readings. Returns the number of activities.
  /// Removes seeded rows: the 'sample-' uuid prefix, or a photo named
  /// 'sample_...' (rows seeded before the prefix existed).
  Future<int> deleteSampleActivities() => _db.transaction(() async {
    const sampleIds =
        r"SELECT id FROM drilling_activities WHERE "
        r"substr(uuid, 1, 7) = 'sample-' OR "
        r"photo_path LIKE '%/sample\_%' ESCAPE '\'";
    await _db.customUpdate(
      'DELETE FROM sensor_readings WHERE activity_id IN ($sampleIds)',
      updates: {_db.sensorReadings},
      updateKind: UpdateKind.delete,
    );
    return _db.customUpdate(
      'DELETE FROM drilling_activities WHERE id IN ($sampleIds)',
      updates: {_db.drillingActivities},
      updateKind: UpdateKind.delete,
    );
  });

  Future<void> _upsertReading(
    int activityId,
    SensorType sensor,
    SensorReadingModel? reading,
  ) async {
    if (reading == null) {
      await _db.customUpdate(
        'DELETE FROM sensor_readings WHERE activity_id = ? AND sensor = ?',
        variables: [
          Variable.withInt(activityId),
          Variable.withString(sensor.dbValue),
        ],
        updates: {_db.sensorReadings},
        updateKind: UpdateKind.delete,
      );
      return;
    }
    await _db.customInsert(
      'INSERT INTO sensor_readings '
      '(activity_id, sensor, x, y, z, std_dev, captured_at) '
      'VALUES (?, ?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(activity_id, sensor) DO UPDATE SET '
      'x = excluded.x, y = excluded.y, z = excluded.z, '
      'std_dev = excluded.std_dev, captured_at = excluded.captured_at',
      variables: [
        Variable.withInt(activityId),
        Variable.withString(sensor.dbValue),
        Variable.withReal(reading.x),
        Variable.withReal(reading.y),
        Variable.withReal(reading.z),
        Variable.withReal(reading.stdDev),
        Variable.withInt(reading.capturedAt.millisecondsSinceEpoch),
      ],
      updates: {_db.sensorReadings},
    );
  }

  Future<List<DrillingActivityModel>> _withReadings(List<QueryRow> rows) async {
    if (rows.isEmpty) return [];
    final ids = rows.map((row) => row.read<int>('id')).toSet();
    final readings = await _db
        .customSelect(
          rows.length == 1
              ? 'SELECT * FROM sensor_readings WHERE activity_id = ?'
              : 'SELECT * FROM sensor_readings',
          variables: rows.length == 1
              ? [Variable.withInt(rows.single.read<int>('id'))]
              : const [],
        )
        .get();
    final byActivity = <int, Map<SensorType, SensorReadingModel>>{};
    for (final row in readings) {
      final id = row.read<int>('activity_id');
      if (!ids.contains(id)) continue;
      byActivity.putIfAbsent(id, () => {})[SensorType.fromDb(
        row.read<String>('sensor'),
      )] = SensorReadingModel(
        x: row.read<double>('x'),
        y: row.read<double>('y'),
        z: row.read<double>('z'),
        stdDev: row.read<double>('std_dev'),
        capturedAt: DateTime.fromMillisecondsSinceEpoch(
          row.read<int>('captured_at'),
          isUtc: true,
        ),
      );
    }
    return rows.map((row) {
      final id = row.read<int>('id');
      final date = row.readNullable<String>('activity_date');
      final work = row.readNullable<String>('work_status');
      final sensors = byActivity[id];
      return DrillingActivityModel(
        id: id,
        uuid: row.read<String>('uuid'),
        holeId: row.read<String>('hole_id'),
        activityDate: date == null ? null : DateTime.parse(date),
        workStatus: work == null ? null : WorkStatus.fromDb(work),
        photoPath: row.readNullable<String>('photo_path'),
        accelerometer: sensors?[SensorType.accelerometer],
        gyroscope: sensors?[SensorType.gyroscope],
        recordStatus: RecordStatus.fromDb(row.read<String>('record_status')),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row.read<int>('created_at'),
          isUtc: true,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          row.read<int>('updated_at'),
          isUtc: true,
        ),
        submittedAt: row.readNullable<int>('submitted_at') == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                row.read<int>('submitted_at'),
                isUtc: true,
              ),
      );
    }).toList();
  }

  static String _dateText(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
