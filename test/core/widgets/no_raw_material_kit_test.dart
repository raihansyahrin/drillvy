import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/core/widgets/app_widgets.dart barrel exists', () {
    expect(File('lib/core/widgets/app_widgets.dart').existsSync(), isTrue);
  });

  test(
    'no raw Material dialogs, sheets, snackbars, or buttons exist outside lib/core/widgets',
    () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final forbidden = RegExp(
        r'\b(showDialog|AlertDialog|showModalBottomSheet|SnackBar|ElevatedButton|FilledButton|OutlinedButton|TextButton)\s*\(',
      );
      final matches = <String>[];

      final files =
          libDir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .where((f) => !f.path.startsWith('lib/core/widgets/'))
              .where((f) => !f.path.startsWith('lib/l10n/generated/'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));

      for (final file in files) {
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (forbidden.hasMatch(lines[i])) {
            matches.add('${file.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }

      expect(
        matches,
        isEmpty,
        reason:
            'Found raw Material kit widgets outside lib/core/widgets:\n'
            '${matches.join('\n')}',
      );
    },
  );
}
