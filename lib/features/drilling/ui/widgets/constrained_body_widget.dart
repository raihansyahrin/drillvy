import 'package:flutter/widgets.dart';

import '../../../../core/layout/window_size_helper.dart';

class ConstrainedBodyWidget extends StatelessWidget {
  const ConstrainedBodyWidget({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (context.windowSize == WindowSize.compact) {
      return child;
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    );
  }
}
