import 'dart:io';

import 'package:drillvy/core/config/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppInfo.full matches the version line in pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml has no version line');
    expect(match!.group(1), AppInfo.full);
  });
}
