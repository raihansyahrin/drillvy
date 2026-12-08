// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DrillingActivitiesTable extends DrillingActivities
    with TableInfo<$DrillingActivitiesTable, DrillingActivity> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DrillingActivitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _holeIdMeta = const VerificationMeta('holeId');
  @override
  late final GeneratedColumn<String> holeId = GeneratedColumn<String>(
    'hole_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activityDateMeta = const VerificationMeta(
    'activityDate',
  );
  @override
  late final GeneratedColumn<String> activityDate = GeneratedColumn<String>(
    'activity_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workStatusMeta = const VerificationMeta(
    'workStatus',
  );
  @override
  late final GeneratedColumn<String> workStatus = GeneratedColumn<String>(
    'work_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recordStatusMeta = const VerificationMeta(
    'recordStatus',
  );
  @override
  late final GeneratedColumn<String> recordStatus = GeneratedColumn<String>(
    'record_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _photoPathMeta = const VerificationMeta(
    'photoPath',
  );
  @override
  late final GeneratedColumn<String> photoPath = GeneratedColumn<String>(
    'photo_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _submittedAtMeta = const VerificationMeta(
    'submittedAt',
  );
  @override
  late final GeneratedColumn<int> submittedAt = GeneratedColumn<int>(
    'submitted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    uuid,
    holeId,
    activityDate,
    workStatus,
    recordStatus,
    photoPath,
    createdAt,
    updatedAt,
    submittedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'drilling_activities';
  @override
  VerificationContext validateIntegrity(
    Insertable<DrillingActivity> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('hole_id')) {
      context.handle(
        _holeIdMeta,
        holeId.isAcceptableOrUnknown(data['hole_id']!, _holeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_holeIdMeta);
    }
    if (data.containsKey('activity_date')) {
      context.handle(
        _activityDateMeta,
        activityDate.isAcceptableOrUnknown(
          data['activity_date']!,
          _activityDateMeta,
        ),
      );
    }
    if (data.containsKey('work_status')) {
      context.handle(
        _workStatusMeta,
        workStatus.isAcceptableOrUnknown(data['work_status']!, _workStatusMeta),
      );
    }
    if (data.containsKey('record_status')) {
      context.handle(
        _recordStatusMeta,
        recordStatus.isAcceptableOrUnknown(
          data['record_status']!,
          _recordStatusMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordStatusMeta);
    }
    if (data.containsKey('photo_path')) {
      context.handle(
        _photoPathMeta,
        photoPath.isAcceptableOrUnknown(data['photo_path']!, _photoPathMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('submitted_at')) {
      context.handle(
        _submittedAtMeta,
        submittedAt.isAcceptableOrUnknown(
          data['submitted_at']!,
          _submittedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DrillingActivity map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DrillingActivity(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      holeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hole_id'],
      )!,
      activityDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}activity_date'],
      ),
      workStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_status'],
      ),
      recordStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_status'],
      )!,
      photoPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}photo_path'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      submittedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}submitted_at'],
      ),
    );
  }

  @override
  $DrillingActivitiesTable createAlias(String alias) {
    return $DrillingActivitiesTable(attachedDatabase, alias);
  }
}

class DrillingActivity extends DataClass
    implements Insertable<DrillingActivity> {
  final int id;
  final String uuid;
  final String holeId;
  final String? activityDate;
  final String? workStatus;
  final String recordStatus;
  final String? photoPath;
  final int createdAt;
  final int updatedAt;
  final int? submittedAt;
  const DrillingActivity({
    required this.id,
    required this.uuid,
    required this.holeId,
    this.activityDate,
    this.workStatus,
    required this.recordStatus,
    this.photoPath,
    required this.createdAt,
    required this.updatedAt,
    this.submittedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uuid'] = Variable<String>(uuid);
    map['hole_id'] = Variable<String>(holeId);
    if (!nullToAbsent || activityDate != null) {
      map['activity_date'] = Variable<String>(activityDate);
    }
    if (!nullToAbsent || workStatus != null) {
      map['work_status'] = Variable<String>(workStatus);
    }
    map['record_status'] = Variable<String>(recordStatus);
    if (!nullToAbsent || photoPath != null) {
      map['photo_path'] = Variable<String>(photoPath);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    if (!nullToAbsent || submittedAt != null) {
      map['submitted_at'] = Variable<int>(submittedAt);
    }
    return map;
  }

  DrillingActivitiesCompanion toCompanion(bool nullToAbsent) {
    return DrillingActivitiesCompanion(
      id: Value(id),
      uuid: Value(uuid),
      holeId: Value(holeId),
      activityDate: activityDate == null && nullToAbsent
          ? const Value.absent()
          : Value(activityDate),
      workStatus: workStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(workStatus),
      recordStatus: Value(recordStatus),
      photoPath: photoPath == null && nullToAbsent
          ? const Value.absent()
          : Value(photoPath),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      submittedAt: submittedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(submittedAt),
    );
  }

  factory DrillingActivity.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DrillingActivity(
      id: serializer.fromJson<int>(json['id']),
      uuid: serializer.fromJson<String>(json['uuid']),
      holeId: serializer.fromJson<String>(json['holeId']),
      activityDate: serializer.fromJson<String?>(json['activityDate']),
      workStatus: serializer.fromJson<String?>(json['workStatus']),
      recordStatus: serializer.fromJson<String>(json['recordStatus']),
      photoPath: serializer.fromJson<String?>(json['photoPath']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      submittedAt: serializer.fromJson<int?>(json['submittedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uuid': serializer.toJson<String>(uuid),
      'holeId': serializer.toJson<String>(holeId),
      'activityDate': serializer.toJson<String?>(activityDate),
      'workStatus': serializer.toJson<String?>(workStatus),
      'recordStatus': serializer.toJson<String>(recordStatus),
      'photoPath': serializer.toJson<String?>(photoPath),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'submittedAt': serializer.toJson<int?>(submittedAt),
    };
  }

  DrillingActivity copyWith({
    int? id,
    String? uuid,
    String? holeId,
    Value<String?> activityDate = const Value.absent(),
    Value<String?> workStatus = const Value.absent(),
    String? recordStatus,
    Value<String?> photoPath = const Value.absent(),
    int? createdAt,
    int? updatedAt,
    Value<int?> submittedAt = const Value.absent(),
  }) => DrillingActivity(
    id: id ?? this.id,
    uuid: uuid ?? this.uuid,
    holeId: holeId ?? this.holeId,
    activityDate: activityDate.present ? activityDate.value : this.activityDate,
    workStatus: workStatus.present ? workStatus.value : this.workStatus,
    recordStatus: recordStatus ?? this.recordStatus,
    photoPath: photoPath.present ? photoPath.value : this.photoPath,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    submittedAt: submittedAt.present ? submittedAt.value : this.submittedAt,
  );
  DrillingActivity copyWithCompanion(DrillingActivitiesCompanion data) {
    return DrillingActivity(
      id: data.id.present ? data.id.value : this.id,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      holeId: data.holeId.present ? data.holeId.value : this.holeId,
      activityDate: data.activityDate.present
          ? data.activityDate.value
          : this.activityDate,
      workStatus: data.workStatus.present
          ? data.workStatus.value
          : this.workStatus,
      recordStatus: data.recordStatus.present
          ? data.recordStatus.value
          : this.recordStatus,
      photoPath: data.photoPath.present ? data.photoPath.value : this.photoPath,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      submittedAt: data.submittedAt.present
          ? data.submittedAt.value
          : this.submittedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DrillingActivity(')
          ..write('id: $id, ')
          ..write('uuid: $uuid, ')
          ..write('holeId: $holeId, ')
          ..write('activityDate: $activityDate, ')
          ..write('workStatus: $workStatus, ')
          ..write('recordStatus: $recordStatus, ')
          ..write('photoPath: $photoPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('submittedAt: $submittedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    uuid,
    holeId,
    activityDate,
    workStatus,
    recordStatus,
    photoPath,
    createdAt,
    updatedAt,
    submittedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DrillingActivity &&
          other.id == this.id &&
          other.uuid == this.uuid &&
          other.holeId == this.holeId &&
          other.activityDate == this.activityDate &&
          other.workStatus == this.workStatus &&
          other.recordStatus == this.recordStatus &&
          other.photoPath == this.photoPath &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.submittedAt == this.submittedAt);
}

class DrillingActivitiesCompanion extends UpdateCompanion<DrillingActivity> {
  final Value<int> id;
  final Value<String> uuid;
  final Value<String> holeId;
  final Value<String?> activityDate;
  final Value<String?> workStatus;
  final Value<String> recordStatus;
  final Value<String?> photoPath;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int?> submittedAt;
  const DrillingActivitiesCompanion({
    this.id = const Value.absent(),
    this.uuid = const Value.absent(),
    this.holeId = const Value.absent(),
    this.activityDate = const Value.absent(),
    this.workStatus = const Value.absent(),
    this.recordStatus = const Value.absent(),
    this.photoPath = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.submittedAt = const Value.absent(),
  });
  DrillingActivitiesCompanion.insert({
    this.id = const Value.absent(),
    required String uuid,
    required String holeId,
    this.activityDate = const Value.absent(),
    this.workStatus = const Value.absent(),
    required String recordStatus,
    this.photoPath = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    this.submittedAt = const Value.absent(),
  }) : uuid = Value(uuid),
       holeId = Value(holeId),
       recordStatus = Value(recordStatus),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<DrillingActivity> custom({
    Expression<int>? id,
    Expression<String>? uuid,
    Expression<String>? holeId,
    Expression<String>? activityDate,
    Expression<String>? workStatus,
    Expression<String>? recordStatus,
    Expression<String>? photoPath,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? submittedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uuid != null) 'uuid': uuid,
      if (holeId != null) 'hole_id': holeId,
      if (activityDate != null) 'activity_date': activityDate,
      if (workStatus != null) 'work_status': workStatus,
      if (recordStatus != null) 'record_status': recordStatus,
      if (photoPath != null) 'photo_path': photoPath,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (submittedAt != null) 'submitted_at': submittedAt,
    });
  }

  DrillingActivitiesCompanion copyWith({
    Value<int>? id,
    Value<String>? uuid,
    Value<String>? holeId,
    Value<String?>? activityDate,
    Value<String?>? workStatus,
    Value<String>? recordStatus,
    Value<String?>? photoPath,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int?>? submittedAt,
  }) {
    return DrillingActivitiesCompanion(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      holeId: holeId ?? this.holeId,
      activityDate: activityDate ?? this.activityDate,
      workStatus: workStatus ?? this.workStatus,
      recordStatus: recordStatus ?? this.recordStatus,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      submittedAt: submittedAt ?? this.submittedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (holeId.present) {
      map['hole_id'] = Variable<String>(holeId.value);
    }
    if (activityDate.present) {
      map['activity_date'] = Variable<String>(activityDate.value);
    }
    if (workStatus.present) {
      map['work_status'] = Variable<String>(workStatus.value);
    }
    if (recordStatus.present) {
      map['record_status'] = Variable<String>(recordStatus.value);
    }
    if (photoPath.present) {
      map['photo_path'] = Variable<String>(photoPath.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (submittedAt.present) {
      map['submitted_at'] = Variable<int>(submittedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DrillingActivitiesCompanion(')
          ..write('id: $id, ')
          ..write('uuid: $uuid, ')
          ..write('holeId: $holeId, ')
          ..write('activityDate: $activityDate, ')
          ..write('workStatus: $workStatus, ')
          ..write('recordStatus: $recordStatus, ')
          ..write('photoPath: $photoPath, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('submittedAt: $submittedAt')
          ..write(')'))
        .toString();
  }
}

class $SensorReadingsTable extends SensorReadings
    with TableInfo<$SensorReadingsTable, SensorReading> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SensorReadingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _activityIdMeta = const VerificationMeta(
    'activityId',
  );
  @override
  late final GeneratedColumn<int> activityId = GeneratedColumn<int>(
    'activity_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES drilling_activities (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sensorMeta = const VerificationMeta('sensor');
  @override
  late final GeneratedColumn<String> sensor = GeneratedColumn<String>(
    'sensor',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _xMeta = const VerificationMeta('x');
  @override
  late final GeneratedColumn<double> x = GeneratedColumn<double>(
    'x',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _yMeta = const VerificationMeta('y');
  @override
  late final GeneratedColumn<double> y = GeneratedColumn<double>(
    'y',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _zMeta = const VerificationMeta('z');
  @override
  late final GeneratedColumn<double> z = GeneratedColumn<double>(
    'z',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stdDevMeta = const VerificationMeta('stdDev');
  @override
  late final GeneratedColumn<double> stdDev = GeneratedColumn<double>(
    'std_dev',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    activityId,
    sensor,
    x,
    y,
    z,
    stdDev,
    capturedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sensor_readings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SensorReading> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('activity_id')) {
      context.handle(
        _activityIdMeta,
        activityId.isAcceptableOrUnknown(data['activity_id']!, _activityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_activityIdMeta);
    }
    if (data.containsKey('sensor')) {
      context.handle(
        _sensorMeta,
        sensor.isAcceptableOrUnknown(data['sensor']!, _sensorMeta),
      );
    } else if (isInserting) {
      context.missing(_sensorMeta);
    }
    if (data.containsKey('x')) {
      context.handle(_xMeta, x.isAcceptableOrUnknown(data['x']!, _xMeta));
    } else if (isInserting) {
      context.missing(_xMeta);
    }
    if (data.containsKey('y')) {
      context.handle(_yMeta, y.isAcceptableOrUnknown(data['y']!, _yMeta));
    } else if (isInserting) {
      context.missing(_yMeta);
    }
    if (data.containsKey('z')) {
      context.handle(_zMeta, z.isAcceptableOrUnknown(data['z']!, _zMeta));
    } else if (isInserting) {
      context.missing(_zMeta);
    }
    if (data.containsKey('std_dev')) {
      context.handle(
        _stdDevMeta,
        stdDev.isAcceptableOrUnknown(data['std_dev']!, _stdDevMeta),
      );
    } else if (isInserting) {
      context.missing(_stdDevMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {activityId, sensor},
  ];
  @override
  SensorReading map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SensorReading(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      activityId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}activity_id'],
      )!,
      sensor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sensor'],
      )!,
      x: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}x'],
      )!,
      y: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}y'],
      )!,
      z: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}z'],
      )!,
      stdDev: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}std_dev'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
      )!,
    );
  }

  @override
  $SensorReadingsTable createAlias(String alias) {
    return $SensorReadingsTable(attachedDatabase, alias);
  }
}

class SensorReading extends DataClass implements Insertable<SensorReading> {
  final int id;
  final int activityId;
  final String sensor;
  final double x;
  final double y;
  final double z;
  final double stdDev;
  final int capturedAt;
  const SensorReading({
    required this.id,
    required this.activityId,
    required this.sensor,
    required this.x,
    required this.y,
    required this.z,
    required this.stdDev,
    required this.capturedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['activity_id'] = Variable<int>(activityId);
    map['sensor'] = Variable<String>(sensor);
    map['x'] = Variable<double>(x);
    map['y'] = Variable<double>(y);
    map['z'] = Variable<double>(z);
    map['std_dev'] = Variable<double>(stdDev);
    map['captured_at'] = Variable<int>(capturedAt);
    return map;
  }

  SensorReadingsCompanion toCompanion(bool nullToAbsent) {
    return SensorReadingsCompanion(
      id: Value(id),
      activityId: Value(activityId),
      sensor: Value(sensor),
      x: Value(x),
      y: Value(y),
      z: Value(z),
      stdDev: Value(stdDev),
      capturedAt: Value(capturedAt),
    );
  }

  factory SensorReading.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SensorReading(
      id: serializer.fromJson<int>(json['id']),
      activityId: serializer.fromJson<int>(json['activityId']),
      sensor: serializer.fromJson<String>(json['sensor']),
      x: serializer.fromJson<double>(json['x']),
      y: serializer.fromJson<double>(json['y']),
      z: serializer.fromJson<double>(json['z']),
      stdDev: serializer.fromJson<double>(json['stdDev']),
      capturedAt: serializer.fromJson<int>(json['capturedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'activityId': serializer.toJson<int>(activityId),
      'sensor': serializer.toJson<String>(sensor),
      'x': serializer.toJson<double>(x),
      'y': serializer.toJson<double>(y),
      'z': serializer.toJson<double>(z),
      'stdDev': serializer.toJson<double>(stdDev),
      'capturedAt': serializer.toJson<int>(capturedAt),
    };
  }

  SensorReading copyWith({
    int? id,
    int? activityId,
    String? sensor,
    double? x,
    double? y,
    double? z,
    double? stdDev,
    int? capturedAt,
  }) => SensorReading(
    id: id ?? this.id,
    activityId: activityId ?? this.activityId,
    sensor: sensor ?? this.sensor,
    x: x ?? this.x,
    y: y ?? this.y,
    z: z ?? this.z,
    stdDev: stdDev ?? this.stdDev,
    capturedAt: capturedAt ?? this.capturedAt,
  );
  SensorReading copyWithCompanion(SensorReadingsCompanion data) {
    return SensorReading(
      id: data.id.present ? data.id.value : this.id,
      activityId: data.activityId.present
          ? data.activityId.value
          : this.activityId,
      sensor: data.sensor.present ? data.sensor.value : this.sensor,
      x: data.x.present ? data.x.value : this.x,
      y: data.y.present ? data.y.value : this.y,
      z: data.z.present ? data.z.value : this.z,
      stdDev: data.stdDev.present ? data.stdDev.value : this.stdDev,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SensorReading(')
          ..write('id: $id, ')
          ..write('activityId: $activityId, ')
          ..write('sensor: $sensor, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('z: $z, ')
          ..write('stdDev: $stdDev, ')
          ..write('capturedAt: $capturedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, activityId, sensor, x, y, z, stdDev, capturedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SensorReading &&
          other.id == this.id &&
          other.activityId == this.activityId &&
          other.sensor == this.sensor &&
          other.x == this.x &&
          other.y == this.y &&
          other.z == this.z &&
          other.stdDev == this.stdDev &&
          other.capturedAt == this.capturedAt);
}

class SensorReadingsCompanion extends UpdateCompanion<SensorReading> {
  final Value<int> id;
  final Value<int> activityId;
  final Value<String> sensor;
  final Value<double> x;
  final Value<double> y;
  final Value<double> z;
  final Value<double> stdDev;
  final Value<int> capturedAt;
  const SensorReadingsCompanion({
    this.id = const Value.absent(),
    this.activityId = const Value.absent(),
    this.sensor = const Value.absent(),
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.z = const Value.absent(),
    this.stdDev = const Value.absent(),
    this.capturedAt = const Value.absent(),
  });
  SensorReadingsCompanion.insert({
    this.id = const Value.absent(),
    required int activityId,
    required String sensor,
    required double x,
    required double y,
    required double z,
    required double stdDev,
    required int capturedAt,
  }) : activityId = Value(activityId),
       sensor = Value(sensor),
       x = Value(x),
       y = Value(y),
       z = Value(z),
       stdDev = Value(stdDev),
       capturedAt = Value(capturedAt);
  static Insertable<SensorReading> custom({
    Expression<int>? id,
    Expression<int>? activityId,
    Expression<String>? sensor,
    Expression<double>? x,
    Expression<double>? y,
    Expression<double>? z,
    Expression<double>? stdDev,
    Expression<int>? capturedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (activityId != null) 'activity_id': activityId,
      if (sensor != null) 'sensor': sensor,
      if (x != null) 'x': x,
      if (y != null) 'y': y,
      if (z != null) 'z': z,
      if (stdDev != null) 'std_dev': stdDev,
      if (capturedAt != null) 'captured_at': capturedAt,
    });
  }

  SensorReadingsCompanion copyWith({
    Value<int>? id,
    Value<int>? activityId,
    Value<String>? sensor,
    Value<double>? x,
    Value<double>? y,
    Value<double>? z,
    Value<double>? stdDev,
    Value<int>? capturedAt,
  }) {
    return SensorReadingsCompanion(
      id: id ?? this.id,
      activityId: activityId ?? this.activityId,
      sensor: sensor ?? this.sensor,
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      stdDev: stdDev ?? this.stdDev,
      capturedAt: capturedAt ?? this.capturedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (activityId.present) {
      map['activity_id'] = Variable<int>(activityId.value);
    }
    if (sensor.present) {
      map['sensor'] = Variable<String>(sensor.value);
    }
    if (x.present) {
      map['x'] = Variable<double>(x.value);
    }
    if (y.present) {
      map['y'] = Variable<double>(y.value);
    }
    if (z.present) {
      map['z'] = Variable<double>(z.value);
    }
    if (stdDev.present) {
      map['std_dev'] = Variable<double>(stdDev.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SensorReadingsCompanion(')
          ..write('id: $id, ')
          ..write('activityId: $activityId, ')
          ..write('sensor: $sensor, ')
          ..write('x: $x, ')
          ..write('y: $y, ')
          ..write('z: $z, ')
          ..write('stdDev: $stdDev, ')
          ..write('capturedAt: $capturedAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DrillingActivitiesTable drillingActivities =
      $DrillingActivitiesTable(this);
  late final $SensorReadingsTable sensorReadings = $SensorReadingsTable(this);
  late final Index idxActivityStatusUpdated = Index(
    'idx_activity_status_updated',
    'CREATE INDEX idx_activity_status_updated ON drilling_activities (record_status, updated_at DESC)',
  );
  late final Index idxActivityHoleDate = Index(
    'idx_activity_hole_date',
    'CREATE INDEX idx_activity_hole_date ON drilling_activities (lower(hole_id), activity_date)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    drillingActivities,
    sensorReadings,
    idxActivityStatusUpdated,
    idxActivityHoleDate,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'drilling_activities',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sensor_readings', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$DrillingActivitiesTableCreateCompanionBuilder =
    DrillingActivitiesCompanion Function({
      Value<int> id,
      required String uuid,
      required String holeId,
      Value<String?> activityDate,
      Value<String?> workStatus,
      required String recordStatus,
      Value<String?> photoPath,
      required int createdAt,
      required int updatedAt,
      Value<int?> submittedAt,
    });
typedef $$DrillingActivitiesTableUpdateCompanionBuilder =
    DrillingActivitiesCompanion Function({
      Value<int> id,
      Value<String> uuid,
      Value<String> holeId,
      Value<String?> activityDate,
      Value<String?> workStatus,
      Value<String> recordStatus,
      Value<String?> photoPath,
      Value<int> createdAt,
      Value<int> updatedAt,
      Value<int?> submittedAt,
    });

final class $$DrillingActivitiesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DrillingActivitiesTable,
          DrillingActivity
        > {
  $$DrillingActivitiesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SensorReadingsTable, List<SensorReading>>
  _sensorReadingsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sensorReadings,
    aliasName: 'drilling_activities__id__sensor_readings__activity_id',
  );

  $$SensorReadingsTableProcessedTableManager get sensorReadingsRefs {
    final manager = $$SensorReadingsTableTableManager(
      $_db,
      $_db.sensorReadings,
    ).filter((f) => f.activityId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_sensorReadingsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DrillingActivitiesTableFilterComposer
    extends Composer<_$AppDatabase, $DrillingActivitiesTable> {
  $$DrillingActivitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get holeId => $composableBuilder(
    column: $table.holeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activityDate => $composableBuilder(
    column: $table.activityDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workStatus => $composableBuilder(
    column: $table.workStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordStatus => $composableBuilder(
    column: $table.recordStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sensorReadingsRefs(
    Expression<bool> Function($$SensorReadingsTableFilterComposer f) f,
  ) {
    final $$SensorReadingsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sensorReadings,
      getReferencedColumn: (t) => t.activityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SensorReadingsTableFilterComposer(
            $db: $db,
            $table: $db.sensorReadings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DrillingActivitiesTableOrderingComposer
    extends Composer<_$AppDatabase, $DrillingActivitiesTable> {
  $$DrillingActivitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get holeId => $composableBuilder(
    column: $table.holeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activityDate => $composableBuilder(
    column: $table.activityDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workStatus => $composableBuilder(
    column: $table.workStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordStatus => $composableBuilder(
    column: $table.recordStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get photoPath => $composableBuilder(
    column: $table.photoPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DrillingActivitiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DrillingActivitiesTable> {
  $$DrillingActivitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get holeId =>
      $composableBuilder(column: $table.holeId, builder: (column) => column);

  GeneratedColumn<String> get activityDate => $composableBuilder(
    column: $table.activityDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get workStatus => $composableBuilder(
    column: $table.workStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordStatus => $composableBuilder(
    column: $table.recordStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get photoPath =>
      $composableBuilder(column: $table.photoPath, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => column,
  );

  Expression<T> sensorReadingsRefs<T extends Object>(
    Expression<T> Function($$SensorReadingsTableAnnotationComposer a) f,
  ) {
    final $$SensorReadingsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sensorReadings,
      getReferencedColumn: (t) => t.activityId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SensorReadingsTableAnnotationComposer(
            $db: $db,
            $table: $db.sensorReadings,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DrillingActivitiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DrillingActivitiesTable,
          DrillingActivity,
          $$DrillingActivitiesTableFilterComposer,
          $$DrillingActivitiesTableOrderingComposer,
          $$DrillingActivitiesTableAnnotationComposer,
          $$DrillingActivitiesTableCreateCompanionBuilder,
          $$DrillingActivitiesTableUpdateCompanionBuilder,
          (DrillingActivity, $$DrillingActivitiesTableReferences),
          DrillingActivity,
          PrefetchHooks Function({bool sensorReadingsRefs})
        > {
  $$DrillingActivitiesTableTableManager(
    _$AppDatabase db,
    $DrillingActivitiesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DrillingActivitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DrillingActivitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DrillingActivitiesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uuid = const Value.absent(),
                Value<String> holeId = const Value.absent(),
                Value<String?> activityDate = const Value.absent(),
                Value<String?> workStatus = const Value.absent(),
                Value<String> recordStatus = const Value.absent(),
                Value<String?> photoPath = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int?> submittedAt = const Value.absent(),
              }) => DrillingActivitiesCompanion(
                id: id,
                uuid: uuid,
                holeId: holeId,
                activityDate: activityDate,
                workStatus: workStatus,
                recordStatus: recordStatus,
                photoPath: photoPath,
                createdAt: createdAt,
                updatedAt: updatedAt,
                submittedAt: submittedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String uuid,
                required String holeId,
                Value<String?> activityDate = const Value.absent(),
                Value<String?> workStatus = const Value.absent(),
                required String recordStatus,
                Value<String?> photoPath = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                Value<int?> submittedAt = const Value.absent(),
              }) => DrillingActivitiesCompanion.insert(
                id: id,
                uuid: uuid,
                holeId: holeId,
                activityDate: activityDate,
                workStatus: workStatus,
                recordStatus: recordStatus,
                photoPath: photoPath,
                createdAt: createdAt,
                updatedAt: updatedAt,
                submittedAt: submittedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DrillingActivitiesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sensorReadingsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (sensorReadingsRefs) db.sensorReadings,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (sensorReadingsRefs)
                    await $_getPrefetchedData<
                      DrillingActivity,
                      $DrillingActivitiesTable,
                      SensorReading
                    >(
                      currentTable: table,
                      referencedTable: $$DrillingActivitiesTableReferences
                          ._sensorReadingsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DrillingActivitiesTableReferences(
                            db,
                            table,
                            p0,
                          ).sensorReadingsRefs,
                      referencedItemsForCurrentItem: (item, referencedItems) =>
                          referencedItems.where((e) => e.activityId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DrillingActivitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DrillingActivitiesTable,
      DrillingActivity,
      $$DrillingActivitiesTableFilterComposer,
      $$DrillingActivitiesTableOrderingComposer,
      $$DrillingActivitiesTableAnnotationComposer,
      $$DrillingActivitiesTableCreateCompanionBuilder,
      $$DrillingActivitiesTableUpdateCompanionBuilder,
      (DrillingActivity, $$DrillingActivitiesTableReferences),
      DrillingActivity,
      PrefetchHooks Function({bool sensorReadingsRefs})
    >;
typedef $$SensorReadingsTableCreateCompanionBuilder =
    SensorReadingsCompanion Function({
      Value<int> id,
      required int activityId,
      required String sensor,
      required double x,
      required double y,
      required double z,
      required double stdDev,
      required int capturedAt,
    });
typedef $$SensorReadingsTableUpdateCompanionBuilder =
    SensorReadingsCompanion Function({
      Value<int> id,
      Value<int> activityId,
      Value<String> sensor,
      Value<double> x,
      Value<double> y,
      Value<double> z,
      Value<double> stdDev,
      Value<int> capturedAt,
    });

final class $$SensorReadingsTableReferences
    extends BaseReferences<_$AppDatabase, $SensorReadingsTable, SensorReading> {
  $$SensorReadingsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $DrillingActivitiesTable _activityIdTable(_$AppDatabase db) => db
      .drillingActivities
      .createAlias('sensor_readings__activity_id__drilling_activities__id');

  $$DrillingActivitiesTableProcessedTableManager get activityId {
    final $_column = $_itemColumn<int>('activity_id')!;

    final manager = $$DrillingActivitiesTableTableManager(
      $_db,
      $_db.drillingActivities,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_activityIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SensorReadingsTableFilterComposer
    extends Composer<_$AppDatabase, $SensorReadingsTable> {
  $$SensorReadingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sensor => $composableBuilder(
    column: $table.sensor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get z => $composableBuilder(
    column: $table.z,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stdDev => $composableBuilder(
    column: $table.stdDev,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DrillingActivitiesTableFilterComposer get activityId {
    final $$DrillingActivitiesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activityId,
      referencedTable: $db.drillingActivities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DrillingActivitiesTableFilterComposer(
            $db: $db,
            $table: $db.drillingActivities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SensorReadingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SensorReadingsTable> {
  $$SensorReadingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sensor => $composableBuilder(
    column: $table.sensor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get x => $composableBuilder(
    column: $table.x,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get y => $composableBuilder(
    column: $table.y,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get z => $composableBuilder(
    column: $table.z,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stdDev => $composableBuilder(
    column: $table.stdDev,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DrillingActivitiesTableOrderingComposer get activityId {
    final $$DrillingActivitiesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.activityId,
      referencedTable: $db.drillingActivities,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DrillingActivitiesTableOrderingComposer(
            $db: $db,
            $table: $db.drillingActivities,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SensorReadingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SensorReadingsTable> {
  $$SensorReadingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sensor =>
      $composableBuilder(column: $table.sensor, builder: (column) => column);

  GeneratedColumn<double> get x =>
      $composableBuilder(column: $table.x, builder: (column) => column);

  GeneratedColumn<double> get y =>
      $composableBuilder(column: $table.y, builder: (column) => column);

  GeneratedColumn<double> get z =>
      $composableBuilder(column: $table.z, builder: (column) => column);

  GeneratedColumn<double> get stdDev =>
      $composableBuilder(column: $table.stdDev, builder: (column) => column);

  GeneratedColumn<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  $$DrillingActivitiesTableAnnotationComposer get activityId {
    final $$DrillingActivitiesTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.activityId,
          referencedTable: $db.drillingActivities,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DrillingActivitiesTableAnnotationComposer(
                $db: $db,
                $table: $db.drillingActivities,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$SensorReadingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SensorReadingsTable,
          SensorReading,
          $$SensorReadingsTableFilterComposer,
          $$SensorReadingsTableOrderingComposer,
          $$SensorReadingsTableAnnotationComposer,
          $$SensorReadingsTableCreateCompanionBuilder,
          $$SensorReadingsTableUpdateCompanionBuilder,
          (SensorReading, $$SensorReadingsTableReferences),
          SensorReading,
          PrefetchHooks Function({bool activityId})
        > {
  $$SensorReadingsTableTableManager(
    _$AppDatabase db,
    $SensorReadingsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SensorReadingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SensorReadingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SensorReadingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> activityId = const Value.absent(),
                Value<String> sensor = const Value.absent(),
                Value<double> x = const Value.absent(),
                Value<double> y = const Value.absent(),
                Value<double> z = const Value.absent(),
                Value<double> stdDev = const Value.absent(),
                Value<int> capturedAt = const Value.absent(),
              }) => SensorReadingsCompanion(
                id: id,
                activityId: activityId,
                sensor: sensor,
                x: x,
                y: y,
                z: z,
                stdDev: stdDev,
                capturedAt: capturedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int activityId,
                required String sensor,
                required double x,
                required double y,
                required double z,
                required double stdDev,
                required int capturedAt,
              }) => SensorReadingsCompanion.insert(
                id: id,
                activityId: activityId,
                sensor: sensor,
                x: x,
                y: y,
                z: z,
                stdDev: stdDev,
                capturedAt: capturedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SensorReadingsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({activityId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (activityId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.activityId,
                                referencedTable: $$SensorReadingsTableReferences
                                    ._activityIdTable(db),
                                referencedColumn:
                                    $$SensorReadingsTableReferences
                                        ._activityIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SensorReadingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SensorReadingsTable,
      SensorReading,
      $$SensorReadingsTableFilterComposer,
      $$SensorReadingsTableOrderingComposer,
      $$SensorReadingsTableAnnotationComposer,
      $$SensorReadingsTableCreateCompanionBuilder,
      $$SensorReadingsTableUpdateCompanionBuilder,
      (SensorReading, $$SensorReadingsTableReferences),
      SensorReading,
      PrefetchHooks Function({bool activityId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DrillingActivitiesTableTableManager get drillingActivities =>
      $$DrillingActivitiesTableTableManager(_db, _db.drillingActivities);
  $$SensorReadingsTableTableManager get sensorReadings =>
      $$SensorReadingsTableTableManager(_db, _db.sensorReadings);
}
