import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/ contains zero Material Icons. references', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final matches = <String>[];
    final pattern = RegExp(r'\bIcons\.');

    final files =
        libDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));

    for (final file in files) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (pattern.hasMatch(lines[i])) {
          matches.add('${file.path}:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      matches,
      isEmpty,
      reason: 'Found Material Icons. usages in lib/:\n${matches.join('\n')}',
    );
  });

  test(
    'lib/ has no direct iconoir_flutter or lucide_icons_flutter imports outside lib/core/widgets',
    () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final matches = <String>[];
      final pattern = RegExp(
        r'''import\s+['"]package:(iconoir_flutter|lucide_icons_flutter)/''',
      );

      final files =
          libDir
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));

      for (final file in files) {
        final normalized = file.path.replaceAll('\\', '/');
        if (normalized.startsWith('lib/core/widgets/')) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (pattern.hasMatch(lines[i])) {
            matches.add('${file.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }

      expect(
        matches,
        isEmpty,
        reason:
            'Found direct icon package imports outside lib/core/widgets/:\n${matches.join('\n')}',
      );
    },
  );
}
