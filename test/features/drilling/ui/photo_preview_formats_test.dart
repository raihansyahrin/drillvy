import 'dart:io';
import 'dart:typed_data';

import 'package:drillvy/core/theme/app_theme.dart';
import 'package:drillvy/features/drilling/ui/widgets/photo_picker_widget.dart';
import 'package:drillvy/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _gif(int w, int h) => Uint8List.fromList([
  0x47, 0x49, 0x46, 0x38, 0x39, 0x61, // GIF89a
  w & 0xFF, w >> 8, h & 0xFF, h >> 8,
]);

/// JPEG with an optional APP0 segment, an optional restart marker, then SOF0.
Uint8List _jpeg(int w, int h, {bool app0 = false, bool restart = false}) =>
    Uint8List.fromList([
      0xFF,
      0xD8,
      if (app0) ...[0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00],
      if (restart) ...[0xFF, 0xD0],
      0xFF,
      0xC0,
      0x00,
      0x11,
      0x08,
      h >> 8,
      h & 0xFF,
      w >> 8,
      w & 0xFF,
      0x03,
      0x01,
      0x22,
      0x00,
      0x02,
      0x11,
      0x01,
      0x03,
      0x11,
      0x01,
    ]);

/// 2x1 24-bit BMP: no header the sync reader knows, so the image stream runs.
Uint8List _bmp() {
  final data = ByteData(62);
  data.setUint8(0, 0x42);
  data.setUint8(1, 0x4D);
  data.setUint32(2, 62, Endian.little);
  data.setUint32(10, 54, Endian.little);
  data.setUint32(14, 40, Endian.little);
  data.setInt32(18, 2, Endian.little);
  data.setInt32(22, 1, Endian.little);
  data.setUint16(26, 1, Endian.little);
  data.setUint16(28, 24, Endian.little);
  data.setUint32(34, 8, Endian.little);
  for (var i = 54; i < 60; i++) {
    data.setUint8(i, 0xFF);
  }
  return data.buffer.asUint8List();
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('photo_fmt_'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> pump(WidgetTester tester, String? path, {String? error}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PhotoPickerWidget(
                photoPath: path,
                pickingPhoto: false,
                readOnly: false,
                errorText: error,
                onPickSource: (_) {},
              ),
            ),
          ),
        ),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  testWidgets('reads size from GIF and JPEG headers, then a new photo', (
    tester,
  ) async {
    final files = {
      'a.gif': _gif(200, 100),
      'b.jpg': _jpeg(120, 160),
      'c.jpg': _jpeg(160, 90, app0: true),
      'd.jpg': _jpeg(90, 90, restart: true),
      'e.jpg': Uint8List.fromList([0xFF, 0xD8, 0x00, 0x00]),
      'f.bmp': _bmp(),
      'g.webp': Uint8List.fromList(List.filled(40, 7)),
    };
    for (final entry in files.entries) {
      final file = File('${dir.path}/${entry.key}')
        ..writeAsBytesSync(entry.value);
      await pump(tester, file.path);
      for (var i = 0; i < 5; i++) {
        await settle(tester);
      }
      expect(find.byType(PhotoPickerWidget), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shows the error text under the photo field', (tester) async {
    await pump(tester, null, error: 'Photo is required');
    expect(find.text('Photo is required'), findsOneWidget);
  });

  testWidgets('opens the fullscreen view of a photo that cannot decode', (
    tester,
  ) async {
    final file = File('${dir.path}/p.jpg')..writeAsBytesSync(_jpeg(100, 100));
    await pump(tester, file.path);
    await settle(tester);
    await tester.tap(find.byType(Image).first);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    for (var i = 0; i < 5; i++) {
      await settle(tester);
    }
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
