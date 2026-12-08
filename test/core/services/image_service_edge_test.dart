import 'dart:io';
import 'dart:typed_data';

import 'package:drillvy/core/resources/data_state.dart';
import 'package:drillvy/core/services/image_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:permission_handler/permission_handler.dart';

class _Picker extends Mock implements ImagePicker {}

void main() {
  test('simultaneous picks with one clock value keep both files', () async {
    final directory = await Directory.systemTemp.createTemp('photo_collision_');
    addTearDown(() => directory.delete(recursive: true));
    final source = File('${directory.path}/source.jpg')..writeAsBytesSync([1]);
    final photos = await Directory('${directory.path}/photos').create();
    final existing = File('${photos.path}/1796731200000.jpg')
      ..writeAsBytesSync([9]);
    final picker = _Picker();
    when(
      () => picker.pickImage(source: ImageSource.camera),
    ).thenAnswer((_) async => XFile(source.path));
    final service = ImageService(
      picker: picker,
      compress: (_, {required maxSide, required quality}) async =>
          Uint8List.fromList([1, 2, 3]),
      permission: (
        status: () async => PermissionStatus.granted,
        request: () async => PermissionStatus.granted,
        openSettings: () async => true,
      ),
      photosDir: () async => photos,
      clock: () => DateTime.fromMillisecondsSinceEpoch(1796731200000),
    );

    final results = await Future.wait([
      service.pick(ImageSource.camera),
      service.pick(ImageSource.camera),
    ]);

    expect(results, everyElement(isA<DataSuccess<String?>>()));
    final paths = results
        .cast<DataSuccess<String?>>()
        .map((result) => result.data)
        .toSet();
    expect(paths.length, 2);
    expect(existing.readAsBytesSync(), [9]);
    for (final photoPath in paths) {
      expect(File(photoPath!).readAsBytesSync(), [1, 2, 3]);
    }
  });
}
