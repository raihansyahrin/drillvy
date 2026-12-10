import 'dart:io';

import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _Picker extends Mock implements ImagePicker {}

class _WriteFailsFile extends Fake implements File {
  _WriteFailsFile(this.path);

  @override
  final String path;
  bool deleted = false;

  @override
  Future<File> create({bool recursive = false, bool exclusive = false}) async =>
      this;

  @override
  Future<File> writeAsBytes(
    List<int> bytes, {
    FileMode mode = FileMode.write,
    bool flush = false,
  }) async => throw const FileSystemException('disk full');

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) async {
    deleted = true;
    return this;
  }
}

void main() {
  late _Picker picker;
  late bool statusAsked;
  late bool settingsOpened;

  ImageService build({Future<Directory> Function()? photosDir}) {
    return ImageService(
      picker: picker,
      compress: (_, {required maxSide, required quality}) async =>
          Uint8List.fromList([1, 2, 3]),
      permission: (
        status: () async {
          statusAsked = true;
          return PermissionStatus.denied;
        },
        request: () async => PermissionStatus.granted,
        openSettings: () async {
          settingsOpened = true;
          return true;
        },
      ),
      photosDir: photosDir ?? () async => Directory.systemTemp,
    );
  }

  setUp(() {
    picker = _Picker();
    statusAsked = false;
    settingsOpened = false;
  });

  test(
    'the camera permission status comes from the permission handler',
    () async {
      final status = await build().cameraStatus();

      expect(status, PermissionStatus.denied);
      expect(statusAsked, isTrue);
    },
  );

  test('opening app settings goes through the permission handler', () async {
    final opened = await build().openSettings();

    expect(opened, isTrue);
    expect(settingsOpened, isTrue);
  });

  test(
    'picking a photo fails with an unknown failure when the picker breaks',
    () async {
      when(
        () => picker.pickImage(source: ImageSource.camera),
      ).thenThrow(StateError('boom'));

      final result = await build().pick(ImageSource.camera);

      expect((result as DataFailed<String?>).failure.code, FailureCode.unknown);
    },
  );

  test(
    'a denied gallery permission is reported as a photo permission failure',
    () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenThrow(PlatformException(code: 'photo_access_denied'));

      final result = await build().pick(ImageSource.gallery);

      expect(
        (result as DataFailed<String?>).failure.code,
        FailureCode.photoPermissionDenied,
      );
    },
  );

  test('recovering a lost photo reports a picker platform error', () async {
    when(
      picker.retrieveLostData,
    ).thenThrow(PlatformException(code: 'camera_access_denied'));

    final result = await build().recoverLostPhoto();

    expect(
      (result as DataFailed<String?>).failure.code,
      FailureCode.photoPermissionDenied,
    );
  });

  test(
    'recovering a lost photo fails with an unknown failure on other errors',
    () async {
      when(picker.retrieveLostData).thenThrow(StateError('boom'));

      final result = await build().recoverLostPhoto();

      expect((result as DataFailed<String?>).failure.code, FailureCode.unknown);
    },
  );

  test(
    'a photo that cannot be written is removed and the pick fails',
    () async {
      final directory = await Directory.systemTemp.createTemp('photo_write_');
      addTearDown(() => directory.delete(recursive: true));
      final source = File('${directory.path}/source.jpg')
        ..writeAsBytesSync([1]);
      when(
        () => picker.pickImage(source: ImageSource.camera),
      ).thenAnswer((_) async => XFile(source.path));
      final broken = _WriteFailsFile('${directory.path}/photo.jpg');

      final result = await IOOverrides.runZoned(
        () => build(photosDir: () async => directory).pick(ImageSource.camera),
        createFile: (_) => broken,
      );

      expect((result as DataFailed<String?>).failure.code, FailureCode.unknown);
      expect(broken.deleted, isTrue);
    },
  );
}
