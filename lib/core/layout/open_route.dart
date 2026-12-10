import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'window_size_helper.dart';

extension OpenRouteX on BuildContext {
  /// Opens [route]. On a wide screen it swaps the detail pane with `go`. On a
  /// phone it pushes a page, so system back and the iOS edge swipe return to
  /// the page below.
  void openRoute(String route) {
    if (useTwoPane) {
      go(route);
    } else {
      unawaited(push(route));
    }
  }
}
