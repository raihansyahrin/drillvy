import 'dart:io';

import 'package:drillvy/core/constants/app_limits.dart';
import 'package:drillvy/core/resources/app_failure.dart';
import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

void main() {
  late Directory tempRoot;
  late Directory photosDir;
  late File sourceFile;
  late _MockImagePicker picker;
  late int statusCalls;
  late int requestCalls;
  late int openSettingsCalls;
  late PermissionStatus nextStatus;
  late PermissionStatus nextRequestStatus;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('image_service_test_');
    photosDir = await Directory('${tempRoot.path}/photos').create();
    sourceFile = File('${tempRoot.path}/source.jpg')
      ..writeAsBytesSync(List<int>.filled(10, 1));
    picker = _MockImagePicker();
    statusCalls = 0;
    requestCalls = 0;
    openSettingsCalls = 0;
    nextStatus = PermissionStatus.granted;
    nextRequestStatus = PermissionStatus.granted;
  });

  tearDown(() async {
    if (tempRoot.existsSync()) {
      await tempRoot.delete(recursive: true);
    }
  });

  ImageService createService({
    required CompressFn compress,
    DateTime Function()? clock,
  }) {
    return ImageService(
      picker: picker,
      compress: compress,
      permission: (
        status: () async {
          statusCalls += 1;
          return nextStatus;
        },
        request: () async {
          requestCalls += 1;
          return nextRequestStatus;
        },
        openSettings: () async {
          openSettingsCalls += 1;
          return true;
        },
      ),
      photosDir: () async => photosDir,
      clock: clock ?? () => DateTime(2026, 12, 8, 10, 0, 0),
    );
  }

  test('saves the first compression attempt under 100000 bytes', () async {
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenAnswer((_) async => XFile(sourceFile.path));
    var calls = 0;
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        calls += 1;
        return Uint8List(calls == 1 ? 150000 : 90000);
      },
    );

    final result = await service.pick(ImageSource.camera);

    expect(calls, 2);
    expect(result, isA<DataSuccess<String?>>());
    final savedPath = (result as DataSuccess<String?>).data;
    expect(savedPath, isNotNull);
    expect(File(savedPath!).lengthSync(), 90000);
  });

  test('never saves a file of exactly 100000 bytes', () async {
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenAnswer((_) async => XFile(sourceFile.path));
    var calls = 0;
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        calls += 1;
        return Uint8List(
          calls == 1 ? AppLimits.maxPhotoBytes : AppLimits.maxPhotoBytes - 1,
        );
      },
    );

    final result = await service.pick(ImageSource.camera);

    expect(calls, 2);
    expect(result, isA<DataSuccess<String?>>());
    final savedPath = (result as DataSuccess<String?>).data;
    expect(savedPath, isNotNull);
    expect(File(savedPath!).lengthSync(), AppLimits.maxPhotoBytes - 1);
  });

  test('returns null and saves nothing when the user cancels', () async {
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenAnswer((_) async => null);
    var calls = 0;
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        calls += 1;
        return Uint8List(1000);
      },
    );

    final result = await service.pick(ImageSource.camera);

    expect(calls, 0);
    expect(result, isA<DataSuccess<String?>>());
    expect((result as DataSuccess<String?>).data, isNull);
    expect(photosDir.listSync(), isEmpty);
  });

  test('fails with photoTooLarge when no attempt fits', () async {
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenAnswer((_) async => XFile(sourceFile.path));
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(AppLimits.maxPhotoBytes);
      },
    );

    final result = await service.pick(ImageSource.camera);

    expect(result, isA<DataFailed<String?>>());
    expect(
      (result as DataFailed<String?>).failure.code,
      FailureCode.photoTooLarge,
    );
    expect(photosDir.listSync(), isEmpty);
  });

  test('maps camera permission denial to photoPermissionDenied', () async {
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenThrow(PlatformException(code: 'camera_access_denied'));
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(1000);
      },
    );

    final result = await service.pick(ImageSource.camera);

    expect(result, isA<DataFailed<String?>>());
    expect(
      (result as DataFailed<String?>).failure.code,
      FailureCode.photoPermissionDenied,
    );
  });

  test('recovers a lost camera photo and compresses it', () async {
    when(() => picker.retrieveLostData()).thenAnswer(
      (_) async => LostDataResponse(
        file: XFile(sourceFile.path),
        type: RetrieveType.image,
      ),
    );
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(80000);
      },
    );

    final result = await service.recoverLostPhoto();

    expect(result, isA<DataSuccess<String?>>());
    final savedPath = (result as DataSuccess<String?>).data;
    expect(savedPath, isNotNull);
    expect(File(savedPath!).lengthSync(), 80000);
  });

  test('recoverLostPhoto returns null when nothing was lost', () async {
    when(
      () => picker.retrieveLostData(),
    ).thenAnswer((_) async => LostDataResponse());
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(80000);
      },
    );

    final result = await service.recoverLostPhoto();

    expect(result, isA<DataSuccess<String?>>());
    expect((result as DataSuccess<String?>).data, isNull);
  });

  test('delete ignores a missing file', () async {
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(1000);
      },
    );

    await service.delete('${photosDir.path}/missing.jpg');
    await service.delete(null);
  });

  test('deleteOrphans keeps referenced photos and removes the rest', () async {
    final keepOne = File('${photosDir.path}/keep_1.jpg')
      ..writeAsBytesSync(const [1, 2, 3]);
    final keepTwo = File('${photosDir.path}/keep_2.jpg')
      ..writeAsBytesSync(const [4, 5, 6]);
    final orphan = File('${photosDir.path}/orphan.jpg')
      ..writeAsBytesSync(const [7, 8, 9]);
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(1000);
      },
    );

    await service.deleteOrphans({keepOne.path, keepTwo.path});

    expect(keepOne.existsSync(), isTrue);
    expect(keepTwo.existsSync(), isTrue);
    expect(orphan.existsSync(), isFalse);
  });

  test('requestCamera asks the system once', () async {
    nextRequestStatus = PermissionStatus.granted;
    final service = createService(
      compress: (_, {required int maxSide, required int quality}) async {
        return Uint8List(1000);
      },
    );

    final status = await service.requestCamera();

    expect(status, PermissionStatus.granted);
    expect(requestCalls, 1);
  });

  test(
    'picking from the gallery requests no permission and disables full metadata',
    () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(sourceFile.path));
      final service = createService(
        compress: (_, {required int maxSide, required int quality}) async {
          return Uint8List(50000);
        },
      );

      final result = await service.pick(ImageSource.gallery);

      expect(result, isA<DataSuccess<String?>>());
      verify(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).called(1);
      expect(statusCalls, 0);
      expect(requestCalls, 0);
      expect(openSettingsCalls, 0);
    },
  );

  test(
    'default compression outputs JPEG with auto rotation and without EXIF',
    () {
      expect(ImageService.compressOptions.format, CompressFormat.jpeg);
      expect(ImageService.compressOptions.autoCorrectionAngle, isTrue);
      expect(ImageService.compressOptions.keepExif, isFalse);
    },
  );
}
