import 'dart:io';

bool _excluded(String file) =>
    file.endsWith('.g.dart') ||
    file.startsWith('lib/l10n/generated/') ||
    file == 'lib/main.dart' ||
    file == 'lib/injection_container.dart' ||
    file == 'lib/features/settings/data/sample_assets.dart';

List<String> uncoveredLines(String lcov) {
  final uncovered = <String>[];
  var file = '';

  for (final line in lcov.split('\n')) {
    if (line.startsWith('SF:')) {
      file = line.substring(3);
    } else if (line.startsWith('DA:') &&
        file.startsWith('lib/') &&
        !_excluded(file)) {
      final fields = line.substring(3).split(',');
      if (fields.length >= 2 && int.tryParse(fields[1]) == 0) {
        uncovered.add('$file:${fields[0]}');
      }
    }
  }

  return uncovered;
}

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/check_coverage.dart coverage/lcov.info',
    );
    exitCode = 1;
    return;
  }

  final lcov = File(args.single).readAsStringSync();
  final uncovered = uncoveredLines(lcov);
  if (uncovered.isNotEmpty) {
    stdout.writeAll(uncovered, '\n');
    stdout.writeln();
    exitCode = 1;
    return;
  }

  var lines = 0;
  var file = '';
  for (final line in lcov.split('\n')) {
    if (line.startsWith('SF:')) {
      file = line.substring(3);
    } else if (line.startsWith('DA:') &&
        file.startsWith('lib/') &&
        !_excluded(file)) {
      lines++;
    }
  }
  stdout.writeln('100.0% ($lines/$lines lines)');
}
