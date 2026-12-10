import 'package:drillvy/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Round 5 item 19: no press ripple anywhere.
void main() {
  test('light and dark themes turn the ripple off', () {
    for (final t in [AppTheme.light(), AppTheme.dark()]) {
      expect(t.splashFactory, NoSplash.splashFactory);
      expect(t.highlightColor, Colors.transparent);
    }
  });
}
