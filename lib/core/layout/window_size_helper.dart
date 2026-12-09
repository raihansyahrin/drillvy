import 'package:flutter/widgets.dart';

enum WindowSize { compact, medium, expanded }

WindowSize windowSizeOf(double width) {
  if (width < 600) return WindowSize.compact;
  if (width < 840) return WindowSize.medium;
  return WindowSize.expanded;
}

/// Two panes only on tablets: shortest side >= 600 dp and width >= 840 dp.
/// A phone in landscape (shortest side under 600) keeps one full-width pane.
bool useTwoPaneOf(Size size) => size.shortestSide >= 600 && size.width >= 840;

/// Tablet list pane width: 35% of the window, clamped to 360..440 dp.
double listPaneWidthOf(double width) => (width * 0.35).clamp(360.0, 440.0);

extension WindowSizeX on BuildContext {
  WindowSize get windowSize => windowSizeOf(MediaQuery.sizeOf(this).width);

  bool get useTwoPane => useTwoPaneOf(MediaQuery.sizeOf(this));
}
