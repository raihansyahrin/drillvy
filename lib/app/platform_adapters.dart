import 'dart:io';
import 'dart:typed_data';

import 'package:drillvy/core/database/app_database.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:drillvy/core/services/sensor_service.dart';
import 'package:drillvy/core/services/settings_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppDatabase openDatabase() => AppDatabase.open();

SettingsService createSettingsService() =>
    SettingsService(SharedPreferencesAsync());

SensorService createSensorService() => SensorService(
  accelerometer: () => accelerometerEventStream(
    samplingPeriod: SensorInterval.gameInterval,
  ).map((event) => (x: event.x, y: event.y, z: event.z)),
  gyroscope: () => gyroscopeEventStream(
    samplingPeriod: SensorInterval.gameInterval,
  ).map((event) => (x: event.x, y: event.y, z: event.z)),
);

ImageService createImageService() => ImageService(
  picker: ImagePicker(),
  compress: (sourcePath, {required maxSide, required quality}) =>
      FlutterImageCompress.compressWithFile(
        sourcePath,
        minWidth: maxSide,
        minHeight: maxSide,
        quality: quality,
        format: ImageService.compressOptions.format,
        autoCorrectionAngle: ImageService.compressOptions.autoCorrectionAngle,
        keepExif: ImageService.compressOptions.keepExif,
      ),
  permission: (
    status: () => Permission.camera.status,
    request: () => Permission.camera.request(),
    openSettings: openAppSettings,
  ),
  photosDir: () async {
    final root = await getApplicationDocumentsDirectory();
    return Directory(path.join(root.path, 'photos'));
  },
);

final Map<String, Uint8List> _sampleAssetCache = {};

Future<void> warmSampleAssets() async {
  for (final name in const ['core_1.jpg', 'core_2.jpg', 'core_3.jpg']) {
    if (_sampleAssetCache.containsKey(name)) continue;
    final data = await rootBundle.load('assets/sample/$name');
    _sampleAssetCache[name] = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
  }
}

Future<String> copySampleAsset(
  String assetName,
  Future<Directory> Function() photosDir,
) async {
  var bytes = _sampleAssetCache[assetName];
  if (bytes == null) {
    final data = await rootBundle.load('assets/sample/$assetName');
    bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    _sampleAssetCache[assetName] = bytes;
  }
  final directory = await photosDir();
  directory.createSync(recursive: true);
  final stamp = DateTime.now().microsecondsSinceEpoch;
  for (var suffix = 0; ; suffix++) {
    final name = suffix == 0
        ? 'sample_${stamp}_$assetName'
        : 'sample_${stamp}_${suffix}_$assetName';
    final file = File(path.join(directory.path, name));
    if (file.existsSync()) continue;
    file.writeAsBytesSync(bytes, flush: true);
    return file.path;
  }
}
