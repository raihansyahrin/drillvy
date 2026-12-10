import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:permission_handler/permission_handler.dart';

import '../constants/app_limits.dart';
import '../resources/app_failure.dart';
import '../resources/data_state.dart';

typedef CompressFn =
    Future<Uint8List?> Function(
      String sourcePath, {
      required int maxSide,
      required int quality,
    });

typedef CameraPermission = ({
  Future<PermissionStatus> Function() status,
  Future<PermissionStatus> Function() request,
  Future<bool> Function() openSettings,
});

class ImageService {
  ImageService({
    required this.picker,
    required this.compress,
    required this.permission,
    required this.photosDir,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const attempts = [
    (side: 1280, quality: 80),
    (side: 1024, quality: 70),
    (side: 1024, quality: 55),
    (side: 800, quality: 60),
    (side: 800, quality: 45),
    (side: 640, quality: 45),
    (side: 480, quality: 40),
  ];

  static const compressOptions = (
    format: CompressFormat.jpeg,
    autoCorrectionAngle: true,
    keepExif: false,
  );

  final ImagePicker picker;
  final CompressFn compress;
  final CameraPermission permission;
  final Future<Directory> Function() photosDir;
  final DateTime Function() _clock;

  Future<PermissionStatus> cameraStatus() => permission.status();

  Future<PermissionStatus> requestCamera() => permission.request();

  Future<bool> openSettings() => permission.openSettings();

  Future<DataState<String?>> pick(ImageSource source) async {
    try {
      final picked = source == ImageSource.gallery
          ? await picker.pickImage(source: source, requestFullMetadata: false)
          : await picker.pickImage(source: source);
      return picked == null
          ? const DataSuccess(null)
          : await _saveCompressed(picked.path);
    } on PlatformException catch (error) {
      return _platformFailure(error);
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.unknown, error));
    }
  }

  Future<DataState<String?>> recoverLostPhoto() async {
    try {
      final lost = await picker.retrieveLostData();
      if (lost.exception case final error?) return _platformFailure(error);
      final file = lost.file;
      return file == null
          ? const DataSuccess(null)
          : await _saveCompressed(file.path);
    } on PlatformException catch (error) {
      return _platformFailure(error);
    } catch (error) {
      return DataFailed(AppFailure(FailureCode.unknown, error));
    }
  }

  Future<DataState<String?>> _saveCompressed(String sourcePath) async {
    for (final attempt in attempts) {
      final bytes = await compress(
        sourcePath,
        maxSide: attempt.side,
        quality: attempt.quality,
      );
      if (bytes == null || bytes.length >= AppLimits.maxPhotoBytes) continue;

      final directory = await photosDir();
      await directory.create(recursive: true);
      final millis = _clock().millisecondsSinceEpoch;
      for (var suffix = 0; ; suffix++) {
        final name = suffix == 0 ? '$millis.jpg' : '${millis}_$suffix.jpg';
        final file = File(path.join(directory.path, name));
        try {
          await file.create(exclusive: true);
        } on FileSystemException {
          if (await file.exists()) continue;
          rethrow;
        }
        try {
          await file.writeAsBytes(bytes, flush: true);
          return DataSuccess(file.path);
        } catch (_) {
          await file.delete();
          rethrow;
        }
      }
    }
    return const DataFailed(AppFailure(FailureCode.photoTooLarge));
  }

  DataFailed<String?> _platformFailure(PlatformException error) {
    final permissionDenied =
        error.code == 'camera_access_denied' ||
        error.code == 'photo_access_denied';
    return DataFailed(
      AppFailure(
        permissionDenied
            ? FailureCode.photoPermissionDenied
            : FailureCode.unknown,
        error,
      ),
    );
  }

  Future<void> delete(String? photoPath) async {
    if (photoPath == null) return;
    final file = File(photoPath);
    try {
      await file.delete();
    } on FileSystemException {
      if (await file.exists()) rethrow;
    }
  }

  /// Deletes photo files not in [keepPaths]. Files modified within [minAge]
  /// are kept (a photo may be being added right now).
  Future<void> deleteOrphans(
    Set<String> keepPaths, {
    Duration minAge = Duration.zero,
  }) async {
    final directory = await photosDir();
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is File && !keepPaths.contains(entity.path)) {
        if (minAge > Duration.zero &&
            _clock().difference(entity.lastModifiedSync()) < minAge) {
          continue;
        }
        await delete(entity.path);
      }
    }
  }
}
