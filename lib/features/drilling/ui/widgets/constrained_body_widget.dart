import 'package:flutter/widgets.dart';

import '../../../../core/layout/window_size_helper.dart';
import '../../../../core/theme/app_tokens.dart';

/// Form and detail use two columns from this content width (phone landscape, tablet).
const double kWideFormWidth = 720;

class ConstrainedBodyWidget extends StatelessWidget {
  const ConstrainedBodyWidget({
    required this.child,
    this.wide = false,
    super.key,
  });

  final Widget child;

  /// Wide layout uses the full width, so the 600 dp cap does not apply.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    if (wide || context.windowSize == WindowSize.compact) {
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

/// Two columns, left first. Each column is at most 560 dp wide.
class FormColumns extends StatelessWidget {
  const FormColumns({required this.left, required this.right, super.key});

  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: 560 * 2 + AppTokens.space16,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: left,
              ),
            ),
            const SizedBox(width: AppTokens.space16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
