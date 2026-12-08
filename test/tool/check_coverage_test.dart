import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_coverage.dart';

void main() {
  test('reports uncovered lines and ignores generated files', () {
    const lcov = '''
SF:lib/a.dart
DA:3,0
end_of_record
SF:lib/b.g.dart
DA:1,0
end_of_record
SF:lib/c.dart
DA:1,2
end_of_record
''';

    expect(uncoveredLines(lcov), ['lib/a.dart:3']);
  });
}
