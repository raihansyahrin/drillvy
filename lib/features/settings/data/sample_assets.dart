import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as path;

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
